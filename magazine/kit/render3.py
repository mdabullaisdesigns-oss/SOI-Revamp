import json, sys, importlib, glob, os
import pymupdf as fz
sys.path.insert(0, '/home/claude/mag/build')
import build3, parts3
from playwright.sync_api import sync_playwright

W = '/home/claude/mag/build/'
REF = '/mnt/user-data/uploads/05702b50-SOI_NOV_DEC_26_Magazine_file.pdf'
MM = 72 / 25.4
TW, TH = 419.53, 595.28
BLEED = 18.0
BOTTOM = TH - 17.5 * MM
FOOT = 'Spirit Of Islam Issue 134 January-February 2027'
PH = {'notice': 2, 'mast': 3, 'infocus': 7}     # page index in the Nov–Dec colour file


def render(plan, out, mode='col'):
    importlib.reload(parts3); importlib.reload(build3)
    open(W + 'mag3.html', 'w').write(build3.build(plan, mode))
    with sync_playwright() as p:
        b = p.chromium.launch(); pg = b.new_page()
        pg.goto('file://' + W + 'mag3.html'); pg.wait_for_load_state('networkidle'); pg.evaluate('document.fonts.ready')
        pg.pdf(path=out, width='148mm', height='210mm', print_background=True, prefer_css_page_size=True); b.close()
    return fz.open(out)


def anchors(doc):
    return {k: (v['page'], v['to'][1] if v.get('to') else 0) for k, v in doc.resolve_names().items()}


def spaces(doc):
    return {k[5:]: (pg, round((BOTTOM - (TH - y)) / MM - 4.8, 1)) for k, (pg, y) in anchors(doc).items() if k.startswith('tail-')}


def footer_font():
    return W + 'fonts/user/SundayAfternoon.otf'


def ref_page(name, num):
    """The previous issue's page, with its footer (and anything issue-specific) removed."""
    d = fz.open(REF)
    p = d[PH[name] if name in PH else name]
    for b in p.get_text('dict')['blocks']:
        for l in b.get('lines', []):
            for s in l['spans']:
                if s['bbox'][1] > 560 or 'ISSUE 133' in s['text']:
                    p.add_redact_annot(fz.Rect(s['bbox']) + (-1, -1, 1, 1))
    if name == 'infocus':
        p.add_redact_annot(fz.Rect(66, 96, 142, 182))
    p.apply_redactions(images=fz.PDF_REDACT_IMAGE_REMOVE, graphics=fz.PDF_REDACT_LINE_ART_NONE)
    if name == 'mast':
        f = fz.Font(fontfile=W + 'fonts/user/NoirPro-Regular.otf') if os.path.exists(W + 'fonts/user/NoirPro-Regular.otf') else fz.Font('helv')
        t = 'ISSUE 134 JANUARY - FEBRUARY 2027'
        p.insert_font(fontname='noir', fontbuffer=f.buffer)
        p.insert_text(((TW - f.text_length(t, 12)) / 2, 220.5), t, fontname='noir', fontsize=12, color=(0x1d / 255, 0x1d / 255, 0x1b / 255))
    if name == 'infocus':
        r = fz.Rect(68, 98, 140, 180)
        p.draw_rect(r, color=None, fill=(1, 1, 1), radius=0.12)
        p.insert_image(r + (12, 16, -12, -16), filename=W + 'img/Peogen-logo_dark.png', keep_proportion=True)
    return d, PH[name] if name in PH else name


def stamp_footer(p, num, ox, oy, dark=False):
    ff = footer_font()
    p.insert_font(fontname='ftr', fontfile=ff)
    p.insert_font(fontname='citab', fontfile=W + 'fonts/CitaPro-Bold.ttf')
    f1 = fz.Font(fontfile=ff); f2 = fz.Font(fontfile=W + 'fonts/CitaPro-Bold.ttf')
    col = (1, 1, 1) if dark else (0x1d / 255, 0x1d / 255, 0x1b / 255)
    y = oy + 577
    tw = f1.text_length(FOOT, 8)
    p.insert_text((ox + 112 + (195 - tw) / 2, y), FOOT, fontname='ftr', fontsize=8, color=col)
    s = f'{num:02d}'
    nw = f2.text_length(s, 10)
    x = ox + (379 - nw) if num % 2 else ox + 28
    p.insert_text((x, y + .4), s, fontname='citab', fontsize=10, color=col)


def compose(src, out, bleed):
    s = fz.open(src)
    an = anchors(s)
    ns, ne = an['news-start'][0], an['news-end'][0]
    phs = {an[f'ph-{k}'][0]: k for k in PH}
    nf = fz.open(W + 'v3assets/news_frame.svg')
    nfpdf = fz.open('pdf', nf.convert_to_pdf())
    o = fz.open()
    B = BLEED if bleed else 0
    PWd, PHd = TW + 2 * B, TH + 2 * B
    trim = fz.Rect(B, B, B + TW, B + TH)
    covers = 0 if bleed else 2
    if not bleed:   # front cover + inside front cover
        o.insert_pdf(fz.open('/home/claude/mag/cover/cover_front.pdf'))
        d, i = ref_page(1, 2); p = o.new_page(width=TW, height=TH); p.show_pdf_page(p.rect, d, i); stamp_footer(p, 2, 0, 0)
    for i in range(s.page_count):
        p = o.new_page(width=PWd, height=PHd)
        num = i + 3
        if i in phs:
            d, k = ref_page(phs[i], num)
            if bleed:
                pix = d[k].get_pixmap(dpi=10); c = pix.pixel(1, pix.height // 2)
                p.draw_rect(p.rect, color=None, fill=tuple(v / 255 for v in c))
            p.show_pdf_page(trim, d, k)
        else:
            pix = s[i].get_pixmap(dpi=10, alpha=False); c = pix.pixel(0, pix.height // 2)
            if bleed and c != (255, 255, 255):
                p.draw_rect(p.rect, color=None, fill=tuple(v / 255 for v in c))
            if ns <= i <= ne:
                if bleed: p.draw_rect(p.rect, color=None, fill=(0x94 / 255, 0xB5 / 255, 0xF0 / 255))
                p.show_pdf_page(trim, nfpdf, 0)
                p.draw_rect(fz.Rect(185, 505, 235, 552) + (B, B, B, B), color=None, fill=(0x94 / 255, 0xB5 / 255, 0xF0 / 255))
            p.show_pdf_page(trim, s, i)
            for dr in s[i].get_drawings():
                r = dr['rect']
                if dr['type'] == 's' and r.y0 < -5:
                    p.draw_rect(fz.Rect(0, 0, TW, 41.3) + (B, B, B, B), color=None, fill=tuple(v / 255 for v in c))
                if dr['type'] == 's' and r.y1 > TH + 5:
                    p.draw_rect(fz.Rect(0, BOTTOM + 1, TW, TH) + (B, B, B, B), color=None, fill=tuple(v / 255 for v in c))
        if i not in (an['contents'][0], an['jubilee'][0]):
            stamp_footer(p, num, B, B)
        if bleed: p.set_trimbox(trim)
    last = s.page_count + 2
    if not bleed:   # inside back + back cover
        d, i = ref_page(50, last + 1); p = o.new_page(width=TW, height=TH); p.show_pdf_page(p.rect, d, i); stamp_footer(p, last + 1, 0, 0)
        o.insert_pdf(fz.open('/home/claude/mag/cover/cover_back.pdf'))
    for i in range(s.page_count):
        for l in s[i].get_links():
            r = l['from']
            if r.width < 3 or r.height < 2: continue
            r = r + (B, B, B, B)
            if l['kind'] == fz.LINK_URI:
                o[i + covers].insert_link({'kind': fz.LINK_URI, 'from': r, 'uri': l['uri']})
            elif l.get('page', -1) >= 0:
                to = l.get('to') or fz.Point(0, TH)
                o[i + covers].insert_link({'kind': fz.LINK_GOTO, 'from': r, 'page': l['page'] + covers, 'to': fz.Point(0, max(0, TH - to.y + B - 8)), 'zoom': 0})
    o.set_metadata({'title': 'Spirit of Islam Issue 134 January-February 2027', 'author': 'Spirit of Islam'})
    o.save(out, garbage=3, deflate=True)
    return o


def make_plan(sp, used=()):
    src = {11 + i: x[2] for i, x in enumerate(json.load(open(W + 'extra_quotes.json')))}
    slots = sorted([k for k, v in sp.items() if v[1] >= 78], key=lambda k: -sp[k][1])
    qs = sorted([i for i in range(len(build3.ALLQ)) if i not in used], key=lambda i: -len(build3.ALLQ[i][0]))
    quotes = {}
    for k in slots:
        for qi in qs:
            if src.get(qi) != k:
                qs.remove(qi); break
        else:
            continue
        hmm = min(sp[k][1] - 31, 120)
        quotes[k] = [[qi, round(hmm / 0.352778, 1)]]
        if not qs: break
    return {'quotes': quotes}


def fix_fit(plan):
    for it in range(8):
        d = render(plan, W + 'fit3.pdf')
        an = anchors(d); bad = []
        for k, v in plan['quotes'].items():
            qp, qy = an[f'qend-{k}']
            if qp != an[f'tail-{k}'][0] or (TH - qy) > BOTTOM + 1:
                bad.append(k); v[0][1] = round(v[0][1] - 30, 1)
        print('fit', it, d.page_count, bad, flush=True)
        if not bad: return plan, d
    return plan, d


def final(plan):
    d = render(plan, W + 'g3.pdf')
    an = anchors(d)
    plan = dict(plan, pages={k: v[0] + 3 for k, v in an.items() if not k.startswith(('tail-', 'news-', 'ph-', 'qend-'))})
    render(plan, W + 'src3.pdf')
    return plan


def tighten():
    """Articles that spill a few lines onto a new page are set slightly tighter so they end a page earlier."""
    plan = {'tight': [], 'nofl': []}
    for it in range(4):
        d = render(plan, W + 'tt.pdf'); sp = spaces(d)
        new = [k for k, v in sp.items() if v[1] > 150 and k not in plan['tight'] and k != 'newsletter']
        print('tighten', it, d.page_count, new, flush=True)
        if not new: break
        plan['tight'] += new
    d = render(plan, W + 'tt.pdf'); sp = spaces(d)
    plan['nofl'] = [k for k, v in sp.items() if v[1] > 185]
    return plan, sp
