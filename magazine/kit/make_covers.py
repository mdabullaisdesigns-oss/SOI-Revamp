import pymupdf as f
from PIL import Image
REF = '/mnt/user-data/uploads/05702b50-SOI_NOV_DEC_26_Magazine_file.pdf'
U = '/home/claude/mag/build/fonts/user/'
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
# 4-page colour print file: outer spread with bleed + inner spread from the previous colour file
s = f.open('/mnt/user-data/uploads/ca3148ea-4_pages_colour_file_SOI_NOV_DEC_26_.pdf')
o = f.open(); SW, SH = s[0].rect.width, s[0].rect.height
p = o.new_page(width=SW, height=SH); p.insert_image(p.rect, filename='clean.jpg')
p.draw_rect(f.Rect(0, 18 + 506.7, 18.5, 18 + 559.3), color=None, fill=(0.169, 0.161, 0.212), fill_opacity=0.5)
p.show_pdf_page(f.Rect(18, 18, 437.53, 613.27), back_np, 0)
for y in (515.17, 550.82):
    p.draw_line((0, 18 + y), (437.53, 18 + y), color=(1, 1, 1), width=0.75)
p.show_pdf_page(f.Rect(437.53, 18, 857.06, 613.27), front_np, 0)
p.set_trimbox(f.Rect(18, 18, SW - 18, SH - 18))
o.insert_pdf(s, from_page=1, to_page=1)
o.save('colour.pdf', garbage=3, deflate=True)
o[0].get_pixmap(dpi=40).save('/tmp/spread.png'); print('ok')
