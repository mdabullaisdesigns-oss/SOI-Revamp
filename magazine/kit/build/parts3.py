"""SOI magazine parts v3 — built from the owner's own SVG assets and the Nov–Dec 2026 InDesign file."""
import re, math, json

A = '/home/claude/mag/build/v3assets/'
PT = 0.352778  # mm per pt


def _paths(svgfile):
    s = open(A + svgfile).read()
    return s


def inline(svgfile, cls, color=None, extra=''):
    """Inline one of the owner's SVGs unchanged, optionally recoloured (fills only)."""
    s = open(A + svgfile).read()
    s = re.sub(r'<\?xml[^>]*>', '', s)
    s = re.sub(r'<svg ', f'<svg class="{cls}" {extra} ', s, 1)
    if color:
        s = re.sub(r'fill:\s*#[0-9a-fA-F]{6}', f'fill: {color}', s)
    # make ids unique-ish per call
    return s


_n = [0]


def _uniq(s):
    _n[0] += 1
    k = f'u{_n[0]}'
    return s.replace('id="clippath"', f'id="cp{k}"').replace('url(#clippath)', f'url(#cp{k})').replace('Layer_', f'{k}L_')




def divider(color=None):
    """Asset_9: the article divider, full text width (347.9 pt)."""
    f = {None: 'divider_Asset_9.svg', '#464276': 'divider_indigo.svg', '#1d1d1b': 'divider_black.svg'}[color]
    return f'<div class="adiv"><img src="v3assets/{f}" alt=""></div>'


def label(lines):
    """Asset_10 label box; the section name is set in Cinzel 8 pt, centred in its inner box."""
    return '<div class="lbl"><img src="v3assets/label_blank.svg" alt=""><div class="lt">' + ''.join(f'<span>{l}</span>' for l in lines) + '</div></div>'


# ---------- Asset_8 blurb frame: fixed width (162 pt), stretches only in height ----------
P8 = re.findall(r'<path class="cls-3" d="([^"]+)"', open(A + 'blurb_Asset_8.svg').read())


def blurb_frame():
    u = PT
    U = lambda v: f'{v * u:.3f}mm'
    sv = lambda vb, d, st: f'<svg class="o" viewBox="{vb}" style="{st}"><path d="{d}" fill="currentColor"/></svg>'
    o = [sv('0 0 162 22', P8[2] + P8[3] + P8[7], f'left:0;top:0;width:{U(162)};height:{U(22)}'),
         sv('0 192.92 162 22', P8[4] + P8[5] + P8[8], f'left:0;bottom:0;width:{U(162)};height:{U(22)}'),
         sv('0 85 13.5 38', P8[1], f'left:0;top:calc(50% - {U(19)});width:{U(13.5)};height:{U(38)}'),
         sv('148.5 85 13.5 38', P8[6], f'right:0;top:calc(50% - {U(19)});width:{U(13.5)};height:{U(38)}')]
    ln = 'position:absolute;background:currentColor;'
    o.append(f'<i style="{ln}left:{U(11.27)};width:{U(1.23)};top:{U(24.5)};bottom:{U(30.5)}"></i>')
    o.append(f'<i style="{ln}right:{U(10.47)};width:{U(1.23)};top:{U(23.8)};bottom:{U(32.6)}"></i>')
    o.append(f'<i style="position:absolute;border:{U(0.61)} solid currentColor;left:{U(17.86)};right:{U(17.68)};top:{U(15.56)};bottom:{U(14.88)}"></i>')
    return '<span class="ofr">' + ''.join(o) + '</span>'


# ---------- quote on a nature photo (as in the Nov–Dec issue) ----------
def _key(W, H, x=0, y=0):
    """Rectangle with the magazine's 'key' corners (12/8/4 pt loops), as in the Nov–Dec quote frames."""
    p = [(12, 0), (12, 8), (4, 8), (4, 4), (8, 4), (8, 12), (0, 12)]
    tl = p
    bl = [(0, H - 12), (8, H - 12), (8, H - 4), (4, H - 4), (4, H - 8), (12, H - 8), (12, H)]
    br = [(W - 12, H), (W - 12, H - 8), (W - 4, H - 8), (W - 4, H - 4), (W - 8, H - 4), (W - 8, H - 12), (W, H - 12)]
    tr = [(W, 12), (W - 8, 12), (W - 8, 4), (W - 4, 4), (W - 4, 8), (W - 12, 8), (W - 12, 0)]
    pts = tl + bl + br + tr
    return 'M' + ' L'.join(f'{a + x:.2f},{b + y:.2f}' for a, b in pts) + ' Z'


def _oct(w, h, c, x, y):
    return f'M{x + c},{y} H{x + w - c} L{x + w},{y + c} V{y + h - c} L{x + w - c},{y + h} H{x + c} L{x},{y + h - c} V{y + c} Z'


def quote_box(text, by, H, photo, style, uid, W=347.5, fs=23.0, printbw=False):
    plain = re.sub('<[^>]+>', '', text + (' — ' + by if by else '')).replace('\ufdfa', 'xx')
    n = len(plain)
    bw = W - 58.6
    # fit the text: shrink until it fits in the box
    while True:
        cpl = max(8, (bw - 30) / (0.47 * fs))
        lines = math.ceil(n / cpl) + (1 if by else 0)
        th = lines * fs * 1.16
        if th + 52 <= H - 34 or fs <= 11:
            break
        fs -= 0.5
    bh = min(H - 34, max(th + 52, H * 0.62))
    bx, by_ = 29.3, (H - bh) / 2
    img = f'<image href="{photo}" x="-1" y="-1" width="{W + 2}" height="{H + 2}" preserveAspectRatio="xMidYMid slice" clip-path="url(#c{uid})"/>'
    if style == 'R':     # key frame + rounded bubble (p13, p17)
        defs = f'<clipPath id="c{uid}"><path d="{_key(W, H)}"/></clipPath>'
        body = img     # no outer border (owner, 16 Dec)
        bub = f'<rect x="{bx}" y="{by_:.2f}" width="{bw}" height="{bh:.2f}" rx="12" ry="12" fill="#000" fill-opacity=".62" stroke="#fff" stroke-opacity=".8" stroke-width="1"/>'
    elif style == 'K':   # key-shaped photo, key-shaped bubble (p11)
        defs = f'<clipPath id="c{uid}"><path d="{_key(W, H)}"/></clipPath>'
        body = img
        bub = f'<path d="{_key(bw + 2, bh, bx - 1, by_)}" fill="#000" fill-opacity=".62" stroke="#fff" stroke-opacity=".8" stroke-width="1"/>'
    elif style == 'O':   # key frame + octagon bubble (p50)
        defs = f'<clipPath id="c{uid}"><path d="{_key(W, H)}"/></clipPath>'
        body = img
        bub = f'<path d="{_oct(bw, bh, 12, bx, by_)}" fill="#000" fill-opacity=".62" stroke="#fff" stroke-opacity=".8" stroke-width="1"/>'
    else:                # 'S' rounded photo with drop shadow + rounded bubble outline (p29)
        defs = f'<clipPath id="c{uid}"><rect x="0" y="0" width="{W - 6}" height="{H - 6}" rx="14" ry="14"/></clipPath>'
        body = (f'<rect x="6" y="6" width="{W - 6}" height="{H - 6}" rx="14" fill="#1d1c1b" fill-opacity=".35"/>'
                + img.replace(f'width="{W + 2}" height="{H + 2}"', f'width="{W - 4}" height="{H - 4}"'))
        bx = 22
        bw = W - 6 - 44
        bub = f'<rect x="{bx}" y="{by_:.2f}" width="{bw}" height="{bh:.2f}" rx="12" fill="#000" fill-opacity=".40" stroke="#fff" stroke-width="1"/>'
    if printbw:   # print file: white, no photo behind the quote; the bubble shape stays as a thin black line
        body = ''
        bub = bub.replace('fill="#000"', 'fill="#fff"').replace('stroke="#fff"', 'stroke="#1d1d1b"').replace('stroke-opacity=".8"', 'stroke-opacity="1"').replace('fill-opacity=".62"', 'fill-opacity="1"')
        uid = uid + 'bw'
    cap = f'<span class="qby">— {by}</span>' if by else ''
    mm = lambda v: f'{v * PT:.2f}mm'
    import base64, io, os
    from PIL import Image
    src = '/home/claude/mag/build/' + photo
    cache = src + '.b64'
    if not os.path.exists(cache):
        im = Image.open(src).convert('RGB'); im.thumbnail((1500, 1500)); b = io.BytesIO(); im.save(b, 'JPEG', quality=86)
        open(cache, 'w').write(base64.b64encode(b.getvalue()).decode())
    data = 'data:image/jpeg;base64,' + open(cache).read()
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}"><defs>{defs}</defs>{body.replace(photo, data)}{bub}</svg>'
    open(f'/home/claude/mag/build/v3assets/q/{uid}.svg', 'w').write(svg)
    return (f'<div class="qbox{" qbw" if printbw else ""}" style="width:{mm(W)};height:{mm(H)}"><img src="v3assets/q/{uid}.svg" style="display:block;width:{mm(W)};height:{mm(H)}" alt="">'
            f'<div class="qtx" style="left:{mm(bx + 14)};top:{mm(by_ + 10)};width:{mm(bw - 28)};height:{mm(bh - 20)};font-size:{fs:.1f}pt"><div>{text}{cap}</div></div></div>')
