import json, sys, importlib
import pymupdf as fz
sys.path.insert(0, '/home/claude/mag/build')
import build2, parts
from playwright.sync_api import sync_playwright

W = '/home/claude/mag/build/'
MM = 72 / 25.4
TRIM_W, TRIM_H = 148 * MM, 210 * MM
BLEED = 18.0
BOTTOM = TRIM_H - 18.5 * MM
FOOT = 'Spirit Of Islam Issue 134 January-February 2027'
_pw = None


def render(plan, mode, out):
    global _pw
    importlib.reload(parts); importlib.reload(build2)
    html = build2.build(plan, mode)
    open(W + f'mag2_{mode}.html', 'w').write(html)
    with sync_playwright() as p:
        b = p.chromium.launch()
        pg = b.new_page()
        pg.goto('file://' + W + f'mag2_{mode}.html')
        pg.wait_for_load_state('networkidle')
        pg.evaluate('document.fonts.ready')
        pg.pdf(path=out, width='148mm', height='210mm', print_background=True, prefer_css_page_size=True)
        b.close()
    return fz.open(out)


def anchors(doc):
    res = {}
    for k, v in doc.resolve_names().items():
        res[k] = (v['page'], v['to'][1] if v.get('to') else 0)
    return res


def spaces(doc):
    out = {}
    for k, (pg, y) in anchors(doc).items():
        if k.startswith('tail-'):
            out[k[5:]] = (pg, round((BOTTOM - (TRIM_H - y)) / MM, 1))
    return out


def news_bg(mode):
    """One full page used under every newsletter page: tinted paper, thin frame, key corners."""
    keys = ''.join(parts.key_corner(p, 11) for p in ('tl', 'tr', 'bl', 'br'))
    col = '#F1EFE4' if mode == 'col' else '#d6d6d6'
    ink = '#204E60' if mode == 'col' else '#333'
    html = f'''<html><head><style>@page{{size:148mm 210mm;margin:0}}body{{margin:0}}
    .p{{width:148mm;height:210mm;background:{col};position:relative;color:{ink}}}
    .f{{position:absolute;inset:6mm 6mm 11mm 6mm;border:.6pt solid {ink}}} .k{{position:absolute;inset:4.2mm 4.2mm 9.2mm 4.2mm}} .k svg{{position:absolute}}
    .f2{{position:absolute;inset:7.2mm 7.2mm 12.2mm 7.2mm;border:.3pt solid {ink}}}</style></head>
    <body><div class="p"><div class="f"></div><div class="f2"></div><div class="k">{keys}</div></div></body></html>'''
    open(W + f'newsbg_{mode}.html', 'w').write(html)
    with sync_playwright() as p:
        b = p.chromium.launch(); pg = b.new_page(); pg.goto('file://' + W + f'newsbg_{mode}.html')
        pg.pdf(path=W + f'newsbg_{mode}.pdf', width='148mm', height='210mm', print_background=True); b.close()


def compose(src, mode, out):
    s = fz.open(src)
    an = anchors(s)
    ns, ne = an['news-start'][0], an['news-end'][0]
    nb = fz.open(W + f'newsbg_{mode}.pdf')
    o = fz.open()
    PW, PH = TRIM_W + 2 * BLEED, TRIM_H + 2 * BLEED
    trim = fz.Rect(BLEED, BLEED, BLEED + TRIM_W, BLEED + TRIM_H)
    f1 = fz.Font(fontfile=W + 'fonts/CitaPro-Regular.ttf'); f2 = fz.Font(fontfile=W + 'fonts/CitaPro-Bold.ttf')
    for i in range(s.page_count):
        p = o.new_page(width=PW, height=PH)
        p.insert_font(fontname='cita', fontfile=W + 'fonts/CitaPro-Regular.ttf')
        p.insert_font(fontname='citab', fontfile=W + 'fonts/CitaPro-Bold.ttf')
        # extend the page's edge colour into the bleed
        pix = s[i].get_pixmap(dpi=20, alpha=False)
        c = pix.pixel(1, pix.height // 2)
        if c != (255, 255, 255):
            p.draw_rect(p.rect, color=None, fill=tuple(v / 255 for v in c))
        news = ns <= i <= ne
        if news:
            p.draw_rect(p.rect, color=None, fill=(0xF1 / 255, 0xEF / 255, 0xE4 / 255) if mode == 'col' else (0xd6 / 255,) * 3)
            p.show_pdf_page(trim, nb, 0)
        p.show_pdf_page(trim, s, i)
        dark = sum(c) < 300
        col = (1, 1, 1) if dark else ((0x20 / 255, 0x4E / 255, 0x60 / 255) if mode == 'col' else (0, 0, 0))
        num = f'{i + 3:02d}'
        y = BLEED + TRIM_H - 13.2
        if not (i == 3):     # the special 50-years page has no footer
            tw = f1.text_length(FOOT, 8)
            p.insert_text((PW / 2 - tw / 2, y), FOOT, fontname='cita', fontsize=8, color=col)
            nw = f2.text_length(num, 10)
            x = (BLEED + TRIM_W - 40 - nw) if i % 2 == 0 else (BLEED + 28)
            p.insert_text((x, y + .5), num, fontname='citab', fontsize=10, color=col)
        p.set_trimbox(trim)
    for i in range(s.page_count):
        for l in s[i].get_links():
            r = l['from']
            if r.width < 3 or r.height < 2:
                continue
            r = r + (BLEED, BLEED, BLEED, BLEED)
            if l['kind'] == fz.LINK_URI:
                o[i].insert_link({'kind': fz.LINK_URI, 'from': r, 'uri': l['uri']})
            elif l.get('page', -1) >= 0:
                to = l.get('to') or fz.Point(0, TRIM_H)
                o[i].insert_link({'kind': fz.LINK_GOTO, 'from': r, 'page': l['page'], 'to': fz.Point(0, max(0, TRIM_H - to.y + BLEED - 8)), 'zoom': 0})
    o.set_metadata({'title': f'Spirit of Islam Issue 134 January-February 2027 ({"colour" if mode == "col" else "B/W print file"})', 'author': 'Spirit of Islam'})
    o.save(out, garbage=3, deflate=True)
    return o


def plan_quotes(mode='col'):
    """Every article starts on a new page; quotes fill the space left at the end of articles."""
    d = render({}, mode, W + 'p1.pdf')
    sp = spaces(d)
    return d, sp


def make_plan(sp):
    src = {11 + i: x[2] for i, x in enumerate(json.load(open(W + 'extra_quotes.json')))}
    slots = sorted([k for k, v in sp.items() if v[1] >= 75 and k != 'wog'], key=lambda k: -sp[k][1])
    qs = sorted(range(len(build2.ALLQ)), key=lambda i: -len(build2.ALLQ[i][0]))
    quotes = {}
    for k in slots:
        for qi in qs:
            if src.get(qi) != k:
                qs.remove(qi); break
        else:
            continue
        quotes[k] = [(qi, round(min(sp[k][1] - 31, 146), 1))]
        if not qs: break
    return {'quotes': quotes}


def final(plan, mode, out):
    d = render(plan, mode, W + f'g_{mode}.pdf')
    an = anchors(d)
    toc = {k: v[0] + 3 for k, v in an.items() if not k.startswith(('tail-', 'news-'))}
    plan = dict(plan, pages=toc)
    render(plan, mode, W + f'src_{mode}.pdf')
    news_bg(mode)
    return compose(W + f'src_{mode}.pdf', mode, out), toc


def fix_fit(plan, mode='col'):
    for it in range(6):
        d = render(plan, mode, W + 'fit.pdf')
        an = anchors(d); bad = []
        for k, v in plan['quotes'].items():
            if an[f'qend-{k}'][0] != an[f'tail-{k}'][0]:
                bad.append(k); v[0][1] = round(v[0][1] - 12, 1)
        print('iter', it, d.page_count, bad, flush=True)
        if not bad:
            return plan, d
    return plan, d
