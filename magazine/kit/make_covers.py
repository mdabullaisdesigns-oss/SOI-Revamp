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
    if idx == 51:
        # the back-cover quote uses exactly the front-cover quote box (owner's rule)
        p.add_redact_annot(f.Rect(12, 101, 408, 163))
        p.apply_redactions(images=f.PDF_REDACT_IMAGE_NONE, graphics=f.PDF_REDACT_LINE_ART_REMOVE_IF_COVERED)
        fr = [dr for dr in f.open(REF)[0].get_drawings() if dr['rect'].y0 > 490 and dr['rect'].width > 300][0]
        dy = 103 - fr['rect'].y0
        sh = p.new_shape()
        for it in fr['items']:
            if it[0] == 'l': sh.draw_line(it[1] + (0, dy), it[2] + (0, dy))
            elif it[0] == 'c': sh.draw_bezier(it[1] + (0, dy), it[2] + (0, dy), it[3] + (0, dy), it[4] + (0, dy))
            elif it[0] == 're': sh.draw_rect(it[1] + (0, dy, 0, dy))
            elif it[0] == 'qu': sh.draw_quad(it[1].transform(f.Matrix(1, 0, 0, 1, 0, dy)))
        sh.finish(color=fr['color'], fill=fr['fill'], width=fr['width'], closePath=True, fill_opacity=0.65)
        sh.commit()
    p.insert_font(fontname='kip', fontbuffer=KIP.buffer)
    for t, r, s in texts: centered(p, t, f.Rect(r), s)
    if idx == 51:
        for y in (515, 551):
            p.draw_line((0, y), (p.rect.width, y), color=(1, 1, 1), width=0.75)
    out = f.open(); out.insert_pdf(d, from_page=idx, to_page=idx)
    withphoto = f.open(); withphoto.insert_pdf(out)
    withphoto[0].insert_image(withphoto[0].rect, filename=photo, overlay=False)
    return out, withphoto

front_np, front = page(0, 'photo_front.jpg', lambda s: s['font'].startswith('Kiprhany') or 'Spirit Of Islam' in s['text'] or s['text'].strip() == '1',
    [('English Bimonthly  Issue 134 January-February', (30, 40, 390, 70), 18),
     ('Wisdom is to overlook other’s shortcomings and remain aware of your own.', (15, 498, 405, 543), 14)])
back_np, back = page(51, 'photo_back.jpg', lambda s: s['font'].startswith('Kiprhany') or 'Spirit Of Islam' in s['text'] or s['text'].strip().isdigit(),
    [('Self-discipline is a master formula by which one can manage all the affairs of one’s life.', (15, 103, 405, 147.2), 14)])
front.save('cover_front.pdf'); back.save('cover_back.pdf')
# 4-page colour print file: outer spread with bleed + inner spread from the previous colour file
s = f.open('/mnt/user-data/uploads/ca3148ea-4_pages_colour_file_SOI_NOV_DEC_26_.pdf')
o = f.open(); SW, SH = s[0].rect.width, s[0].rect.height
p = o.new_page(width=SW, height=SH); p.insert_image(p.rect, filename='clean.jpg')
p.draw_rect(f.Rect(0, 18 + 507, 18, 18 + 559), color=None, fill=(0.169, 0.161, 0.212), fill_opacity=0.75)
p.show_pdf_page(f.Rect(18, 18, 437.53, 613.27), back_np, 0)
for y in (515, 551):
    p.draw_line((0, 18 + y), (437.53, 18 + y), color=(1, 1, 1), width=0.75)
p.show_pdf_page(f.Rect(437.53, 18, 857.06, 613.27), front_np, 0)
p.set_trimbox(f.Rect(18, 18, SW - 18, SH - 18))
o.insert_pdf(s, from_page=1, to_page=1)
o.save('colour.pdf', garbage=3, deflate=True)
o[0].get_pixmap(dpi=40).save('/tmp/spread.png'); print('ok')
