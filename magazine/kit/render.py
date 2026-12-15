import json, sys, re, asyncio
import pymupdf as fz
sys.path.insert(0, '/home/claude/mag/build')
import importlib, build
from playwright.sync_api import sync_playwright

W = '/home/claude/mag/build/'
MM = 72 / 25.4
TRIM_W, TRIM_H = 148 * MM, 210 * MM
BLEED = 18.0
BOTTOM = TRIM_H - 18.5 * MM   # bottom of the text area


def render(plan, out):
    importlib.reload(build)
    html = build.build(plan)
    open(W + 'mag.html', 'w').write(html)
    with sync_playwright() as p:
        b = p.chromium.launch()
        pg = b.new_page()
        pg.goto('file://' + W + 'mag.html')
        pg.wait_for_load_state('networkidle')
        pg.evaluate('document.fonts.ready')
        pg.pdf(path=out, width='148mm', height='210mm', print_background=True, prefer_css_page_size=True)
        b.close()
    return fz.open(out)


def anchors(doc):
    """Map element id -> (page index, y) using the internal links Chromium writes.
    We add an invisible index of links on the last page is not needed: use named destinations."""
    res = {}
    try:
        names = doc.resolve_names()
    except Exception:
        names = {}
    for k, v in names.items():
        res[k] = (v['page'], v['to'][1] if v.get('to') else 0)
    return res


def analyse(doc):
    an = anchors(doc)
    return an


if __name__ == '__main__':
    d = render({}, W + 'pass1.pdf')
    an = analyse(d)
    print(d.page_count, list(an.items())[:40])


def spaces(doc):
    an = anchors(doc)
    out = {}
    for k, (pg, y) in an.items():
        if k.startswith('tail-'):
            yd = TRIM_H - y
            out[k[5:]] = (pg, round((BOTTOM - yd) / MM, 1))
    return out


ORDER = [a['id'] for a in build.A[1:]]


def make_plan():
    d = render({}, W + 'pass1.pdf')
    sp = spaces(d)
    slots = sorted([k for k in sp if k not in ('newsletter', 'wog')], key=lambda k: -sp[k][1])
    qslots = slots[:11]
    flow = []
    for k in slots[11:]:
        if sp[k][1] >= 55:
            nxt = ORDER[ORDER.index(k) + 1]
            flow.append(nxt)
    plan = {'flow': flow}
    d = render(plan, W + 'pass2.pdf')
    sp = spaces(d)
    # quotes, longest text to the biggest space
    qs = sorted(range(11), key=lambda i: -build.qsize(i))
    cands = sorted([k for k in sp if k not in ('newsletter',)], key=lambda k: -sp[k][1])[:11]
    quotes, fullq = {}, []
    for qi, k in zip(qs, cands):
        h = min(sp[k][1] - 26, 150)
        if h >= 55:
            quotes[k] = [(qi, round(h, 1))]
        else:
            fullq.append((k, qi))
    plan.update(quotes=quotes, fullq=fullq)
    return plan, sp


def greedy_plan():
    plan = {'flow': [], 'quotes': {}}
    left = sorted(range(11), key=lambda i: -build.qsize(i))  # longest first
    d = render(plan, W + 'g.pdf')
    for i, k in enumerate(ORDER[:-1]):
        nxt = ORDER[i + 1]
        s = spaces(d)[k][1]
        if k == 'newsletter':
            continue
        if s >= 95 and left:
            plan['quotes'][k] = [(left.pop(0), round(min(s - 26, 150), 1))]
        elif s >= 55 and nxt != 'newsletter':
            plan['flow'].append(nxt)
        else:
            continue
        d = render(plan, W + 'g.pdf')
        print(k, s, plan, d.page_count, flush=True)
    return plan, d


FOOT = 'Spirit Of Islam Issue 134 January-February 2027'


def compose(src, out):
    s = fz.open(src)
    an = anchors(s)
    ns, ne = an['news-start'][0], an['news-end'][0]
    o = fz.open()
    PW, PH = TRIM_W + 2 * BLEED, TRIM_H + 2 * BLEED
    trim = fz.Rect(BLEED, BLEED, BLEED + TRIM_W, BLEED + TRIM_H)
    for i in range(s.page_count):
        p = o.new_page(width=PW, height=PH)
        p.insert_font(fontname='cita', fontfile=W + 'fonts/CitaPro-Regular.ttf')
        p.insert_font(fontname='citab', fontfile=W + 'fonts/CitaPro-Bold.ttf')
        dark = (i == 2)
        news = ns <= i <= ne
        if dark:
            p.draw_rect(p.rect, color=None, fill=(0x3b / 255,) * 3)
        if news:
            p.draw_rect(p.rect, color=None, fill=(178 / 255,) * 3)
            p.insert_image(trim, filename=W + 'orn/news_frame.png')
        p.show_pdf_page(trim, s, i)
        # footer
        col = (1, 1, 1) if dark else (0, 0, 0)
        num = f'{i + 3:02d}'
        y = BLEED + TRIM_H - 13.2
        fw = fz.get_text_length(FOOT, fontname='Times-Roman', fontsize=8)
        f1 = fz.Font(fontfile=W + 'fonts/CitaPro-Regular.ttf'); f2 = fz.Font(fontfile=W + 'fonts/CitaPro-Bold.ttf')
        tw = f1.text_length(FOOT, 8)
        p.insert_text((PW / 2 - tw / 2, y), FOOT, fontname='cita', fontsize=8, color=col)
        nw = f2.text_length(num, 10)
        x = (BLEED + TRIM_W - 40 - nw) if i % 2 == 0 else (BLEED + 28)
        p.insert_text((x, y + .5), num, fontname='citab', fontsize=10, color=col)
        # crop marks
        for (cx, cy) in () and ((BLEED, BLEED), (BLEED + TRIM_W, BLEED), (BLEED, BLEED + TRIM_H), (BLEED + TRIM_W, BLEED + TRIM_H)):
            sx = -1 if cx == BLEED else 1
            sy = -1 if cy == BLEED else 1
            for c in ((0, 0, 0),):
                p.draw_line((cx + sx * 3, cy), (cx + sx * 15, cy), color=(1, 1, 1), width=1.2)
                p.draw_line((cx, cy + sy * 3), (cx, cy + sy * 15), color=(1, 1, 1), width=1.2)
                p.draw_line((cx + sx * 3, cy), (cx + sx * 15, cy), color=c, width=.3)
                p.draw_line((cx, cy + sy * 3), (cx, cy + sy * 15), color=c, width=.3)
        p.set_trimbox(trim)
    # links
    for i in range(s.page_count):
        for l in s[i].get_links():
            r = l['from']
            if r.width < 3 or r.height < 2:
                continue
            r = r + (BLEED, BLEED, BLEED, BLEED)
            if l['kind'] == fz.LINK_URI:
                o[i].insert_link({'kind': fz.LINK_URI, 'from': r, 'uri': l['uri']})
            elif l.get('page', -1) >= 0:
                to = l.get('to') or fz.Point(0, 0)
                o[i].insert_link({'kind': fz.LINK_GOTO, 'from': r, 'page': l['page'], 'to': fz.Point(0, max(0, TRIM_H - to.y + BLEED - 8)), 'zoom': 0})
    o.set_metadata({'title': 'Spirit of Islam Issue 134 January-February 2027 (B/W print file)', 'author': 'Spirit of Islam'})
    o.save(out, garbage=3, deflate=True)
    return o


def final(plan, out):
    d = render(plan, W + 'g.pdf')
    an = anchors(d)
    plan['pages'] = {k: v[0] + 3 for k, v in an.items() if not k.startswith(('tail-', 'news-'))}
    d = render(plan, W + 'final_src.pdf')
    return compose(W + 'final_src.pdf', out)
