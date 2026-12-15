"""Reusable SVG/HTML parts for the SOI magazine (colour + B/W)."""
import json, math, re

P = json.load(open('/home/claude/mag/build/orn/asset8_paths.json'))
# P[0] inner rect, P[1] left knot+line, P[2] TL curl, P[3] TR curl, P[4] BR curl, P[5] BL curl,
# P[6] right knot+line, P[7] top knot+line, P[8] bottom knot+line   (Asset_8, viewBox 162 x 214.92)


def _svg(vb, d, style):
    return f'<svg class="o" viewBox="{vb}" style="{style}" preserveAspectRatio="xMidYMid meet"><path d="{d}" fill="currentColor"/></svg>'


def ornament_frame(u=0.3):
    """Asset_8 frame that stretches to the size of its parent (position:relative)."""
    U = lambda v: f'{v * u:.3f}mm'
    out = []
    out.append(_svg('3 1 20 19', P[2], f'left:{U(3)};top:{U(1)};width:{U(20)};height:{U(19)}'))
    out.append(_svg('139 1 21 21', P[3], f'right:{U(2)};top:{U(1)};width:{U(21)};height:{U(21)}'))
    out.append(_svg('139 193 21 21', P[4], f'right:{U(2)};bottom:{U(0.9)};width:{U(21)};height:{U(21)}'))
    out.append(_svg('2 193 21 20', P[5], f'left:{U(2)};bottom:{U(1.9)};width:{U(21)};height:{U(20)}'))
    # side knots, centred
    out.append(_svg('0 85 13.5 38', P[1], f'left:0;top:calc(50% - {U(19)});width:{U(13.5)};height:{U(38)}'))
    out.append(_svg('148.5 85 13.5 38', P[6], f'right:0;top:calc(50% - {U(19)});width:{U(13.5)};height:{U(38)}'))
    out.append(_svg('60 0 44 13', P[7], f'left:calc(50% - {U(22)});top:0;width:{U(44)};height:{U(13)}'))
    out.append(_svg('60 202 44 13', P[8], f'left:calc(50% - {U(22)});bottom:0;width:{U(44)};height:{U(13)}'))
    # stretching lines
    ln = 'position:absolute;background:currentColor;'
    out.append(f'<i style="{ln}left:{U(11.27)};width:{U(1.23)};top:{U(24.5)};bottom:{U(30.5)}"></i>')
    out.append(f'<i style="{ln}right:{U(10.47)};width:{U(1.23)};top:{U(23.8)};bottom:{U(32.6)}"></i>')
    out.append(f'<i style="{ln}top:{U(9.8)};height:{U(1.14)};left:{U(30.3)};right:{U(28.5)}"></i>')
    out.append(f'<i style="{ln}bottom:{U(10.4)};height:{U(1.14)};left:{U(30.3)};right:{U(28.5)}"></i>')
    out.append(f'<i style="position:absolute;border:{U(1.2)} solid currentColor;left:{U(17.9)};right:{U(17.7)};top:{U(15.6)};bottom:{U(14.9)}"></i>')
    return '<span class="ofr">' + ''.join(out) + '</span>'


# ---------- In Focus "key" corner (from the Nov-Dec In Focus page) ----------
KEY = ('M0 0-.001-1.946H1.99V0ZM-2.015 1.932V3.804H-3.997V1.928ZM11.312-10.856V-3.861L4.008-3.866V-10.856ZM-6.144-30.948V-3.862-1.938H-4.127-2.015V0L-6.014-.001V.057 1.924 5.69H-6.01V5.728H-2.015V5.73H.003L.001 1.936 2.002 1.941V3.845 5.77H4.02 31.592V3.845H4.02V1.945L17.029 1.972 17.03 .002 4.008 0V-1.946H11.312 13.31 13.33V-3.86-12.548L13.335-12.78H1.99V-10.856-3.868L-.002-3.869-.008-16.536H-2.015V-3.871-3.862H-4.127V-30.948Z')


def key_corner(pos, size_mm=13):
    tf = {'tl': '', 'tr': 'scaleX(-1)', 'bl': 'scaleY(-1)', 'br': 'scale(-1,-1)'}[pos]
    v = {'tl': 'top:0;left:0', 'tr': 'top:0;right:0', 'bl': 'bottom:0;left:0', 'br': 'bottom:0;right:0'}[pos]
    return (f'<svg class="key" viewBox="0 0 38.5 37.5" style="{v};width:{size_mm}mm;height:{size_mm * 37.5 / 38.5:.2f}mm;transform:{tf}">'
            f'<path transform="matrix(1,0,0,-1,6.5,6)" d="{KEY}" fill="currentColor"/></svg>')


# ---------- quote boxes: five designs from the previous issue ----------
def _notched(W, H, s):
    return (f'M{s},0 H{W - s} V{s} H{W} V{H - s} H{W - s} V{H} H{s} V{H - s} H0 V{s} H{s} Z')


def _chamfer(W, H, c, x=0, y=0):
    return (f'M{x + c},{y} H{x + W - c} L{x + W},{y + c} V{y + H - c} L{x + W - c},{y + H} H{x + c} L{x},{y + H - c} V{y + c} Z')


def _rrect(x, y, w, h, r):
    return f'<rect x="{x:.2f}" y="{y:.2f}" width="{w:.2f}" height="{h:.2f}" rx="{r}" ry="{r}"'


def _keyframe(W, H, s=3.2, sw=0.28):
    """Thin frame with stepped 'key' corners and a small square in each notch (p13/p17/p50 style)."""
    t = s * 0.85
    d = (f'M{s},0 H{W - s} V{t} H{W} V{H - t} H{W - s} V{H} H{s} V{H - t} H0 V{t} H{s} Z')
    q = s * 0.34
    sq = ''.join(f'<rect x="{x:.2f}" y="{y:.2f}" width="{q:.2f}" height="{q:.2f}" fill="none" stroke="currentColor" stroke-width="{sw}"/>'
                 for x, y in ((s * 0.3, s * 0.3), (W - s * 0.3 - q, s * 0.3), (s * 0.3, H - s * 0.3 - q), (W - s * 0.3 - q, H - s * 0.3 - q)))
    return f'<path d="{d}" fill="none" stroke="currentColor" stroke-width="{sw}"/>' + sq


def fit_font(text, w, h, lo=9.5, hi=21):
    n = len(re.sub('<[^>]+>', '', text))
    s = math.sqrt(0.50 * w * h / (n * 0.46 * 1.22 * 0.1245))
    return max(lo, min(hi, s))


def quote_box(text, by, W, H, photo, style, uid):
    """Return HTML for a quote-on-photo box of W x H mm in one of 5 styles (A-E)."""
    img = lambda clip, x, y, w, h: (f'<image href="{photo}" x="{x}" y="{y}" width="{w}" height="{h}" preserveAspectRatio="xMidYMid slice" clip-path="url(#{clip})"/>')
    defs, body = '', ''
    if style == 'A':      # notched photo + dots, thin rounded line bubble
        s = 4.4
        defs = f'<clipPath id="c{uid}"><path d="{_notched(W, H, s)}"/></clipPath>'
        body = img(f'c{uid}', 0, 0, W, H) + f'<path d="{_notched(W, H, s)}" fill="#000" fill-opacity=".38"/>'
        q = 1.1
        body += ''.join(f'<rect x="{x:.2f}" y="{y:.2f}" width="{q}" height="{q}" fill="currentColor"/>' for x, y in ((1.7, 1.7), (W - 1.7 - q, 1.7), (1.7, H - 1.7 - q), (W - 1.7 - q, H - 1.7 - q)))
        bx, by_, bw, bh = 9, 8, W - 18, H - 16
        body += _rrect(bx, by_, bw, bh, 3.2) + ' fill="none" stroke="#fff" stroke-width=".35"/>'
    elif style == 'B':    # key frame, photo inside, dark rounded bubble with white line
        pad = 2.6
        defs = f'<clipPath id="c{uid}"><rect x="{pad}" y="{pad}" width="{W - 2 * pad}" height="{H - 2 * pad}"/></clipPath>'
        body = _keyframe(W, H) + img(f'c{uid}', pad, pad, W - 2 * pad, H - 2 * pad)
        bx, by_, bw, bh = 13, 13, W - 26, H - 26
        body += _rrect(bx, by_, bw, bh, 3.2) + ' fill="#000" fill-opacity=".45" stroke="#fff" stroke-opacity=".8" stroke-width=".3"/>'
    elif style == 'C':    # chamfered photo, dimmed, rounded line bubble
        c = 4.2
        defs = f'<clipPath id="c{uid}"><path d="{_chamfer(W, H, c)}"/></clipPath>'
        body = img(f'c{uid}', 0, 0, W, H) + f'<path d="{_chamfer(W, H, c)}" fill="#000" fill-opacity=".42"/>'
        bx, by_, bw, bh = 8, 8, W - 16, H - 16
        body += _rrect(bx, by_, bw, bh, 3.6) + ' fill="none" stroke="#fff" stroke-opacity=".85" stroke-width=".35"/>'
    elif style == 'D':    # rounded photo with soft shadow and white edge, inner rounded line
        defs = f'<clipPath id="c{uid}">{_rrect(0, 0, W - 2.2, H - 2.2, 4)}/></clipPath>'
        body = (_rrect(2.2, 2.2, W - 2.2, H - 2.2, 4) + ' fill="#000" fill-opacity=".16"/>' +
                _rrect(1.2, 1.2, W - 2.2, H - 2.2, 4) + ' fill="#000" fill-opacity=".10"/>' +
                img(f'c{uid}', 0, 0, W - 2.2, H - 2.2) +
                _rrect(0, 0, W - 2.2, H - 2.2, 4) + ' fill="#000" fill-opacity=".36" stroke="#fff" stroke-width=".4"/>')
        bx, by_, bw, bh = 7, 7, W - 16.2, H - 16.2
        body += _rrect(bx, by_, bw, bh, 3.4) + ' fill="none" stroke="#fff" stroke-opacity=".75" stroke-width=".3"/>'
    else:                 # 'E' key frame + chamfered dark bubble
        pad = 2.6
        defs = f'<clipPath id="c{uid}"><rect x="{pad}" y="{pad}" width="{W - 2 * pad}" height="{H - 2 * pad}"/></clipPath>'
        body = _keyframe(W, H) + img(f'c{uid}', pad, pad, W - 2 * pad, H - 2 * pad)
        bx, by_, bw, bh = 13, 12, W - 26, H - 24
        body += f'<path d="{_chamfer(bw, bh, 3.2, bx, by_)}" fill="#000" fill-opacity=".48"/>'
    ix, iy, iw, ih = bx + 5, by_ + 4, bw - 10, bh - 8
    fs = fit_font(text + by, iw, ih)
    cap = f'<span class="qby">— {by}</span>' if by else ''
    return (f'<div class="qbox q{style}" style="width:{W}mm;height:{H}mm">'
            f'<svg viewBox="0 0 {W} {H}" width="{W}mm" height="{H}mm"><defs>{defs}</defs>{body}</svg>'
            f'<div class="qtx" style="left:{ix}mm;top:{iy}mm;width:{iw}mm;height:{ih}mm;font-size:{fs:.1f}pt"><div>{text}{cap}</div></div></div>')


def divider():
    return ('<div class="adiv"><svg viewBox="0 0 100 4" preserveAspectRatio="none"><line x1="0" y1="1.2" x2="100" y2="1.2"/><line x1="0" y1="2.8" x2="100" y2="2.8"/></svg>'
            '<svg class="dia" viewBox="0 0 10 10"><rect x="2.2" y="2.2" width="5.6" height="5.6" transform="rotate(45 5 5)"/><rect x="3.8" y="3.8" width="2.4" height="2.4" transform="rotate(45 5 5)" class="in"/></svg></div>')


def label_box(text):
    return f'<div class="lbl">{ornament_frame(0.2)}<div class="lin">{text}</div></div>'
