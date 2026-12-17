import json, sys, importlib, glob, os
import pymupdf as fz
sys.path.insert(0, '/home/claude/mag/build')
import build3, parts3
QUOTES_ORIG = build3.QUOTES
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
    """Free space (mm) at the foot of each article's last page, measured from what is actually printed there
    (text, pictures, frames), ignoring the concluding ornament and any end quote."""
    an = anchors(doc)
    ids = [a['id'] for a in build3.ordered()]
    starts = sorted([an[i][0] for i in ids if i in an] + [an[k][0] for k in ('jubilee', 'jubilee2', 'ph-infocus', 'ph-mast', 'contents') if k in an])
    out = {}
    for i in ids:
        if i not in an: continue
        later = [p for p in starts if p > an[i][0]]
        last = (later[0] - 1) if later else doc.page_count - 1
        p = doc[last]
        bot = 0
        for w in p.get_text('words'): bot = max(bot, w[3])
        for im in p.get_image_info():
            if (im['width'], im['height']) == (542, 292): continue      # concluding ornament
            if im['bbox'][3] - im['bbox'][1] > 0: bot = max(bot, im['bbox'][3])
        q = an.get(f'qend-{i}')
        for d in p.get_drawings():
            r_ = d['rect']
            if r_.height > 400: continue
            bot = max(bot, r_.y1)
        if q and q[0] == last:  # quote already on the page: measure above it
            bot = min(bot, TH - q[1])
        out[i] = (last, round((BOTTOM - bot) / MM, 1))
    return out


def footer_font():
    return W + 'fonts/user/SundayAfternoon.otf'


WHITE_BG = ['/CS1 cs 1 0.937 0.804  scn', '/CS1 cs 0.925 0.631 0.761  scn', '/CS1 cs 0.953 0.91 0.984  scn']


def ref_page(name, num, bw=False):
    """The previous issue's page, with its footer (and anything issue-specific) removed.
    bw: the print file — the page's coloured backgrounds become white (owner, 17 Dec)."""
    d = fz.open(REF)
    p = d[PH[name] if name in PH else name]
    if bw:
        for x in p.get_contents():
            c = d.xref_stream(x).decode('latin1')
            for k in WHITE_BG:
                c = c.replace(k, '/CS1 cs 1 1 1  scn')
            d.update_stream(x, c.encode('latin1'))
    for b in p.get_text('dict')['blocks']:
        for l in b.get('lines', []):
            for s in l['spans']:
                if s['bbox'][1] > 560 or 'ISSUE 133' in s['text']:
                    p.add_redact_annot(fz.Rect(s['bbox']) + (-1, -1, 1, 1))
    p.apply_redactions(images=fz.PDF_REDACT_IMAGE_NONE, graphics=fz.PDF_REDACT_LINE_ART_NONE)
    if name == 'mast':
        f = fz.Font(fontfile=W + 'fonts/user/NoirPro-Regular.otf') if os.path.exists(W + 'fonts/user/NoirPro-Regular.otf') else fz.Font('helv')
        t = 'ISSUE 134 JANUARY - FEBRUARY 2027'
        p.insert_font(fontname='noir', fontbuffer=f.buffer)
        p.insert_text(((TW - f.text_length(t, 12)) / 2, 220.5), t, fontname='noir', fontsize=12, color=(0x1d / 255, 0x1d / 255, 0x1b / 255))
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


def compose(src, out, bleed, bw=False):
    s = fz.open(src)
    an = anchors(s)
    ns, ne = (an['news-start'][0], an['news-end'][0]) if 'news-start' in an else (-1, -2)
    phs = {an[f'ph-{k}'][0]: k for k in PH if f'ph-{k}' in an}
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
            d, k = ref_page(phs[i], num, bw)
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
            p.show_pdf_page(trim, s, i, keep_proportion=False)
            for dr in s[i].get_drawings():
                r = dr['rect']
                if dr['type'] == 's' and r.y0 < -5:
                    p.draw_rect(fz.Rect(0, 0, TW, 41.3) + (B, B, B, B), color=None, fill=tuple(v / 255 for v in c))
                if dr['type'] == 's' and r.y1 > TH + 5:
                    p.draw_rect(fz.Rect(0, BOTTOM + 1, TW, TH) + (B, B, B, B), color=None, fill=tuple(v / 255 for v in c))
        if i not in (an['contents'][0], an['jubilee'][0], an.get('jubilee2', (-9,))[0]):
            stamp_footer(p, num, B, B)
        if bleed: p.set_trimbox(trim)
    last = s.page_count + 2
    if not bleed:   # inside back + back cover
        # inside back cover: the Public Notice (client, 17 Dec)
        d, i = ref_page('notice', last + 1); p = o.new_page(width=TW, height=TH); p.show_pdf_page(p.rect, d, i); stamp_footer(p, last + 1, 0, 0)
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
        # newsletter dividers are only fillers: none at the top or at the foot of a page
        tops = [k for k, (pg, y) in an.items() if k.startswith('sep') and ((TH - y) < 60 or (TH - y) > BOTTOM - 75)]
        new = [k for k in tops if k not in plan.setdefault('hidesep', [])]
        if new:
            plan['hidesep'] += new; bad.append('sep')
        # a blurb must stay inside its own article (a float near the end can be pushed onto the next article's page)
        for k, (pg, y) in an.items():
            if k.startswith('bl-'):
                _, aid, j = k.split('-', 2)
                if f'tail-{aid}' in an and pg > an[f'tail-{aid}'][0]:
                    plan['bshift'][aid][int(j)] -= 2; bad.append(k)
        for k, v in list(plan['quotes'].items()):
            qp, qy = an[f'qend-{k}']
            ref = an['news-end'][0] if k == 'newsletter' and 'news-end' in an else an[f'tail-{k}'][0]
            if qp != ref or (TH - qy) > BOTTOM + 1:
                bad.append(k)
                if k == 'newsletter': plan['quotes'].pop(k)
                else: v[0][1] = round(v[0][1] - 30, 1)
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


FLR = 0.537   # flourish height / width


def blurb_gaps(doc):
    """Widest gap between words on the justified lines beside each blurb (pt)."""
    an = anchors(doc); out = {}
    for k, (pg, y) in an.items():
        if not k.startswith('bl-'): continue
        top = TH - y
        p = doc[pg]
        lines = {}
        for w in p.get_text('words'):
            if top - 4 <= w[1] <= top + 260:
                lines.setdefault((w[5], w[6]), []).append(w)
        blocks = {}
        for (b, l) in lines: blocks.setdefault(b, []).append(l)
        worst = 0
        for (b, l), ws in lines.items():
            if l == max(blocks[b]): continue                 # the last line of a paragraph is not justified
            ws.sort(key=lambda w: w[0])
            if ws[-1][2] - ws[0][0] > 250: continue          # a full-width line, not beside the blurb
            for a, c in zip(ws, ws[1:]):
                worst = max(worst, c[0] - a[2])
        out[k] = round(worst, 1)
    return out


def fix_blurbs(plan, rounds=14, limit=7.5, state=None):
    """Place each blurb (always floated in a corner, never centred) where the justified text beside it has no wide
    word gaps: try moving it up or down by paragraphs and changing the gap between blurb and text (4.5, 3, 6, 7.5 mm).
    The blurb keeps its fixed width. Resumable: state is saved to fixb.json."""
    combos = [(s, m) for s in (0, 1, -1, 2, -2, 3, -3) for m in (4.5, 3.0, 6.0, 7.5)][1:]
    st = state or {'best': {}, 'tried': {}}
    for it in range(rounds):
        d = render(plan, W + 'tb.pdf')
        g = blurb_gaps(d)
        moved = False
        for k, gap in g.items():
            _, aid, j = k.split('-', 2); j = int(j)
            sh = plan.setdefault('bshift', {}).setdefault(aid, [])
            while len(sh) <= j: sh.append(0)
            cur = (sh[j], plan.setdefault('bmar', {}).get(k, 4.5))
            if k not in st['best'] or gap < st['best'][k][0]: st['best'][k] = [gap, list(cur)]
            if st['best'][k][0] <= limit:
                sh[j], plan['bmar'][k] = st['best'][k][1]; continue
            n = st['tried'].get(k, 0)
            if n < len(combos):
                sh[j], plan['bmar'][k] = combos[n]; st['tried'][k] = n + 1; moved = True
            else:
                sh[j], plan['bmar'][k] = st['best'][k][1]
        print('blurbs', it, {k: v for k, v in g.items() if v > limit}, flush=True)
        json.dump({'plan': {'bshift': plan['bshift'], 'bmar': plan['bmar']}, 'state': st}, open(W + 'fixb.json', 'w'))
        if not moved: break
    for k, (gap, (s_, m_)) in st['best'].items():
        _, aid, j = k.split('-', 2)
        plan['bshift'][aid][int(j)] = s_; plan['bmar'][k] = m_
    return plan


def tighten2(bl=None):
    # bl: saved blurb placement {'bshift':…, 'bblock':…} from fix_blurbs (blurbs whose narrow column still gaps are centred as blocks)
    plan = dict({'tight': [], 'tight2': [], 'nofl': []}, **bl) if bl else fix_blurbs({'tight': [], 'tight2': [], 'nofl': []})
    for it in range(5):
        d = render(plan, W + 'tt.pdf'); sp = spaces(d)
        spill = [k for k, v in sp.items() if v[1] > 150]
        print('tighten', it, d.page_count, spill, flush=True)
        if not spill: break
        for k in spill:
            if k not in plan['tight']: plan['tight'].append(k)
            elif k not in plan['tight2']: plan['tight2'].append(k)
        if all(k in plan['tight2'] for k in spill) and it > 2: break
    # an article whose last page is mostly empty: tighten it only if that saves the page
    d = render(plan, W + 'tt.pdf'); sp = spaces(d)
    for k, v in sorted(sp.items(), key=lambda x: -x[1][1]):
        if d.page_count % 4 == 0: break      # print needs a multiple of 4 pages
        if v[1] < 50 or k in plan['tight2']: continue
        t = dict(plan, tight=plan['tight'] + [k]) if k not in plan['tight'] else dict(plan, tight2=plan['tight2'] + [k])
        d2 = render(t, W + 'tx.pdf')
        if d2.page_count < d.page_count:
            plan = t; d = d2; print('tighten saves a page:', k, d.page_count, flush=True)
    d = render(plan, W + 'tt.pdf'); sp = spaces(d)
    return plan, d, sp


from PIL import Image as _I
ASPECT = {n: (lambda im: im.size[0] / im.size[1])(_I.open(W + f'img/col/{n}.jpg')) for n in build3.QPHOTO}


def plan_fill(plan, sp):
    """End-of-article fill: a quote (as large as the space allows) under a flourish; otherwise a larger flourish; nothing if the space is tiny."""
    nq = len(QUOTES_ORIG)
    src = {nq + i: x[2] for i, x in enumerate(json.load(open(W + 'extra_quotes.json')))}
    order = list(range(nq)) + [i for i in range(nq, len(build3.ALLQ))]
    plan['quotes'], plan['flw'], plan['nofl'], plan['flm'], plan['qnofl'] = {}, {}, [], {}, []
    plan['note'] = None
    pool = list(build3.QPHOTO)
    cand = sorted([k for k, v in sp.items()], key=lambda k: -sp[k][1])
    for k in cand:
        s = sp[k][1]
        if s >= 186 or s < 13:
            plan['nofl'].append(k); continue
        if k == 'newsletter':
            # newsletter: no photo quote; a short text quote only if a good amount of space is left
            if s >= 45 and order:
                qi = min(order, key=lambda q: len(build3.ALLQ[q][0])); order.remove(qi)
                plan['quotes'][k] = [[qi, 0]]
                plan['flm'][k] = round(min(max((s - 40) * 0.62, 4), 75), 1)   # divider + quote set lower in the free space
            continue
        if s >= 45 and not plan.get('note') and k not in ('newsletter', 'wog', 'faq'):
            plan['note'] = k      # the client's note to readers, in place of a quote: ornament, gap, note, spread evenly
            fw = min(32, max(22, (s - 55) * 0.5)); plan['flw'][k] = round(fw, 1)
            gap = max(4, (s - fw * FLR - 48) / 3)
            plan['flm'][k] = round(min(gap, 28), 1)
            continue
        if s >= 72 and order:
            qi = next((q for q in order if src.get(q) != k), None)
            pick = None
            if qi is not None:
                fw = 20
                avail = min(s - fw * FLR - 16, 165)
                for ph in pool:
                    asp = ASPECT[ph]; nat = 122.6 / asp
                    if nat <= avail: h, w, sc = nat, 122.6, avail - nat
                    else: h, w = avail, avail * asp; sc = (122.6 - w) * 1.5
                    if h < 55 or w < 85: continue
                    if pick is None or sc < pick[0]: pick = (sc, ph, h)
            if pick:
                order.remove(qi); pool.remove(pick[1])
                h = pick[2]
                nat = 122.6 / ASPECT[pick[1]]
                if h < nat - 1:      # photo limited by height: leave the ornament out so the photo and its text are larger
                    plan.setdefault('qnofl', []).append(k)
                    h = min(nat, h + fw * FLR + 8)
                plan['quotes'][k] = [[qi, round(h / 0.352778, 1), pick[1]]]
                plan['flw'][k] = fw
                continue
        # no quote: the ornament a little larger and set lower, in the middle of the upper part of the free space
        fw = min(32, (s - 14) / FLR)
        if fw < 12: plan['nofl'].append(k); continue
        plan['flw'][k] = round(fw, 1)
        plan['flm'][k] = round(min(max((s - fw * FLR - 6) / 2 + 2, 3), 30), 1)   # centred in the free space, a little lower
    return plan
