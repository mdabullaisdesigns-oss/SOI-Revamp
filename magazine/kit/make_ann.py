"""Announcement PDF for a new SOI issue, made from the previous issue's announcement.
Usage: python3 make_ann.py "January & February" https://link-to-issue out.pdf"""
import sys, io, pymupdf as f, qrcode
months, url, out = sys.argv[1], sys.argv[2], sys.argv[3]
SRC = '/mnt/user-data/uploads/9865aa5b-Announcement_SOI_NOV_DEC_26.pdf'
d = f.open(SRC); p = d[0]
old = f.Rect(78, 203, 282, 228)
qr_r = f.Rect(146.5, 323, 230.5, 407)
p.add_redact_annot(old)
p.add_redact_annot(qr_r)
p.apply_redactions(images=f.PDF_REDACT_IMAGE_NONE, graphics=f.PDF_REDACT_LINE_ART_REMOVE_IF_COVERED, text=f.PDF_REDACT_TEXT_REMOVE)
# new month line, same font size and colour, centred like the original
font = f.Font(fontfile='/home/claude/mag/build/fonts/Alice-Regular.ttf')
p.insert_font(fontname='alice', fontbuffer=font.buffer)
size = 18.1
w = font.text_length(months, size)
p.insert_text(((360 - w) / 2, 222), months, fontname='alice', fontsize=size, color=(0, 0x2e / 255, 0x48 / 255))
# new QR code
q = qrcode.QRCode(border=0, error_correction=qrcode.constants.ERROR_CORRECT_M, box_size=20); q.add_data(url); q.make()
buf = io.BytesIO(); q.make_image(fill_color='black', back_color='white').save(buf, 'PNG')
inner = f.Rect(qr_r.x0 + 4, qr_r.y0 + 4, qr_r.x1 - 4, qr_r.y1 - 4)
p.insert_image(inner, stream=buf.getvalue())
for l in p.get_links():
    if 'page_id' in l.get('uri', ''):
        l['uri'] = url; p.update_link(l)
p.insert_link({'kind': f.LINK_URI, 'from': inner, 'uri': url})
d.set_metadata({'title': f'Spirit of Islam - The Latest Magazine of {months}'})
d.save(out, garbage=3, deflate=True)
print('ok', [l.get('uri') for l in f.open(out)[0].get_links()])
