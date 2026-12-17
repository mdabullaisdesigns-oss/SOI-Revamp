import pymupdf as f
from PIL import Image
REF = '/mnt/user-data/uploads/05702b50-SOI_NOV_DEC_26_Magazine_file.pdf'
U = '/home/claude/mag/build/fonts/user/'
import os, sys
def fit(src, dst, fx=0.5, fy=0.5):
    """Crop a photo to the 148 x 210 cover shape around the focus point (fx, fy)."""
    im = Image.open(src).convert('RGB'); W, H = im.size; r = 148 / 210
    if W / H > r: w, h = round(H * r), H
    else: w, h = W, round(W / r)
    x = min(max(round(W * fx - w / 2), 0), W - w); y = min(max(round(H * fy - h / 2), 0), H - h)
    im.crop((x, y, x + w, y + h)).save(dst, quality=93)
if os.environ.get('COVER_FRONT'):
    fit(os.environ['COVER_FRONT'], 'photo_front.jpg', float(os.environ.get('FX', .5)), float(os.environ.get('FY', .5)))
    fit(os.environ['COVER_BACK'], 'photo_back.jpg', float(os.environ.get('BX', .5)), float(os.environ.get('BY', .5)))
else:
    im = Image.open('clean.jpg'); W, H = im.size; mm = W / 308.7
    box = lambda x0, x1: (round(x0 * mm), round(6.35 * mm), round(x1 * mm), round(216.35 * mm))
    im.crop(box(6.35, 154.35)).save('photo_back.jpg', quality=93)
    im.crop(box(154.35, 302.35)).save('photo_front.jpg', quality=93)
KIP = f.Font(fontfile=U + 'Kiprhany.ttf')

def centered(p, text, rect, size):
    # one line if it fits, otherwise two balanced lines; every line centred, block centred vertically
    words = text.split()
    if KIP.text_length(text, size) <= rect.width - 24:
        lines = [text]
    else:
        best = min(range(1, len(words)), key=lambda i: abs(KIP.text_length(' '.join(words[:i]), size) - KIP.text_length(' '.join(words[i:]), size)))
        lines = [' '.join(words[:best]), ' '.join(words[best:])]
    lh = size * 1.22
    y = rect.y0 + (rect.height - lh * len(lines)) / 2 + size * 0.85
    for ln in lines:
        p.insert_text((rect.x0 + (rect.width - KIP.text_length(ln, size)) / 2, y), ln, fontname='kip', fontsize=size, color=(1, 1, 1)); y += lh

def page(idx, photo, redact_if, texts):
    d = f.open(REF); p = d[idx]
    for b in p.get_text('dict')['blocks']:
        for l in b.get('lines', []):
            for s in l['spans']:
                if redact_if(s): p.add_redact_annot(f.Rect(s['bbox']) + (-1, -1, 1, 1))
    p.apply_redactions(images=f.PDF_REDACT_IMAGE_REMOVE, graphics=f.PDF_REDACT_LINE_ART_NONE)
    # quote boxes: the front-cover box design on both covers, a little taller for padding above and below the text
    FR = [dr for dr in f.open(REF)[0].get_drawings() if dr['rect'].y0 > 490 and dr['rect'].width > 300][0]
    def box(top, hn):
        y0, y1 = FR['rect'].y0, FR['rect'].y1
        def m(pt):
            y = pt.y
            if y - y0 <= 14: ny = top + (y - y0)
            elif y1 - y <= 14: ny = top + hn - (y1 - y)
            else: ny = top + 14 + (y - y0 - 14) * (hn - 28) / (y1 - y0 - 28)
            return f.Point(pt.x, ny)
        sh = p.new_shape()
        for it in FR['items']:
            if it[0] == 'l': sh.draw_line(m(it[1]), m(it[2]))
            elif it[0] == 'c': sh.draw_bezier(m(it[1]), m(it[2]), m(it[3]), m(it[4]))
        sh.finish(color=FR['color'], fill=FR['fill'], width=FR['width'], closePath=True, fill_opacity=0.65)
        sh.commit()
    if idx in (0, 51):
        old = f.Rect(10, 480, 410, 546) if idx == 0 else f.Rect(10, 99, 410, 166)
        p.add_redact_annot(old)
        p.apply_redactions(images=f.PDF_REDACT_IMAGE_NONE, graphics=f.PDF_REDACT_LINE_ART_REMOVE_IF_TOUCHED)
        if idx == 0: box(482.5, 60)
        else: box(103, 60)
    p.insert_font(fontname='kip', fontbuffer=KIP.buffer)
    for t, r, s in texts: centered(p, t, f.Rect(r), s)
    if idx == 51:
        for y in (515.17, 550.82):
            p.draw_line((0, y), (p.rect.width, y), color=(1, 1, 1), width=0.75)
    out = f.open(); out.insert_pdf(d, from_page=idx, to_page=idx)
    withphoto = f.open(); withphoto.insert_pdf(out)
    withphoto[0].insert_image(withphoto[0].rect, filename=photo, overlay=False)
    return out, withphoto

front_np, front = page(0, 'photo_front.jpg', lambda s: s['font'].startswith('Kiprhany') or 'Spirit Of Islam' in s['text'] or s['text'].strip() == '1',
    [('English Bimonthly  Issue 134 January-February', (30, 40, 390, 70), 18),
     ('Wisdom is to overlook other’s shortcomings and remain aware of your own.', (15, 482.5, 405, 542.5), 14)])
back_np, back = page(51, 'photo_back.jpg', lambda s: s['font'].startswith('Kiprhany') or 'Spirit Of Islam' in s['text'] or s['text'].strip().isdigit(),
    [('Self-discipline is a master formula by which one can manage all the affairs of one’s life.', (15, 103, 405, 163), 14)])
front.save('cover_front.pdf'); back.save('cover_back.pdf')
# 4-page colour print file: each spread on a page with an 18 pt WHITE margin and crop marks (owner's rule:
# nothing of the artwork in the margin), the covers exactly centred inside the trim
s = f.open('/mnt/user-data/uploads/ca3148ea-4_pages_colour_file_SOI_NOV_DEC_26_.pdf')
o = f.open(); SW, SH = s[0].rect.width, s[0].rect.height
M = 18
TRIM = f.Rect(M, M, SW - M, SH - M)
def marks(p, mid=True):
    sh = p.new_shape()
    xs = [TRIM.x0, TRIM.x1] + ([(TRIM.x0 + TRIM.x1) / 2] if mid else [])
    for x in xs:                               # vertical marks above and below the trim
        sh.draw_line((x, 1), (x, M - 4)); sh.draw_line((x, SH - M + 4), (x, SH - 1))
    for y in (TRIM.y0, TRIM.y1):               # horizontal marks left and right of the trim
        sh.draw_line((1, y), (M - 4, y)); sh.draw_line((SW - M + 4, y), (SW - 1, y))
    sh.finish(color=(0, 0, 0), width=0.3); sh.commit()
p = o.new_page(width=SW, height=SH)
half = (TRIM.x1 - TRIM.x0) / 2
B = f.Rect(TRIM.x0, TRIM.y0, TRIM.x0 + half, TRIM.y1); F = f.Rect(TRIM.x0 + half, TRIM.y0, TRIM.x1, TRIM.y1)
p.insert_image(B, filename='photo_back.jpg'); p.insert_image(F, filename='photo_front.jpg')
p.show_pdf_page(B, back_np, 0); p.show_pdf_page(F, front_np, 0)
for y in (515.17, 550.82):
    p.draw_line((B.x0, M + y), (B.x1, M + y), color=(1, 1, 1), width=0.75)
marks(p)
p.set_trimbox(TRIM); p.set_bleedbox(TRIM)
q = o.new_page(width=SW, height=SH)              # inner spread from the previous issue, also cut to the trim
# inner spread: inside front (left) + inside back = Public Notice (right), as in the colour magazine file
MAG = f.open('/home/claude/mag/build/COL21.pdf')
q.show_pdf_page(f.Rect(TRIM.x0, TRIM.y0, TRIM.x0 + half, TRIM.y1), MAG, 1)
q.show_pdf_page(f.Rect(TRIM.x0 + half, TRIM.y0, TRIM.x1, TRIM.y1), MAG, MAG.page_count - 2)
marks(q)
q.set_trimbox(TRIM); q.set_bleedbox(TRIM)
o.save('colour.pdf', garbage=3, deflate=True)
o[0].get_pixmap(dpi=40).save('/tmp/spread.png'); print('ok')
