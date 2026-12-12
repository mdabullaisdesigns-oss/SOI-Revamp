"""Render one website tutorial video from film.py's screenshots and timeline.

  python3 render.py <film dir> <voice dir> <out dir> [--fonts DIR]

Makes <out>/<name>-1080p.mp4 (master), <out>/<name>.mp4 (1280x720 web copy), <out>/<name>.webp (poster,
960 px) and <out>/<name>-sheet.jpg (contact sheet for review).
Look: the real site in a clean browser window on a cream stage; slow eased push-ins; a gliding cursor with a
gold click ring; word-by-word captions (key words in gold); the dove drawing itself in gold at the start;
a teal end card with the logo, the site address and Up next. Voice Charon over a soft ambient bed (no instruments).
"""
import json, math, os, re, subprocess, sys, wave
from collections import deque
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
sys.path.insert(0, os.path.dirname(__file__))
import plan

W, H, FPS = 1920, 1080, 30
TEAL, TEAL2, GOLD, CREAM, STAGE = (23, 58, 72), (32, 78, 96), (212, 204, 115), (238, 238, 229), (244, 242, 234)
WX, BAR = 240, 36                       # browser window: content 1440x900 at x=240; title bar 36 px
WY = 40                                 # window top
CX0, CY0 = WX, WY + BAR                 # content origin on the stage
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SITE_ADDR = "spiritofislam.co.in"

def ease(x): x = min(1, max(0, x)); return x * x * (3 - 2 * x)
def ease3(x): x = min(1, max(0, x)); return 4 * x ** 3 if x < .5 else 1 - (-2 * x + 2) ** 3 / 2
def lerp(a, b, p): return a + (b - a) * p

# ---------- fonts ----------
FONTS = {}
def font(kind, size):
    k = (kind, size)
    if k not in FONTS:
        if kind == "cita": f = ImageFont.truetype(os.path.join(ROOT, "site/fonts/CitaPro-Bold.otf"), size)
        else:
            f = ImageFont.truetype(FONT_JAKARTA, size)
            try: f.set_variation_by_axes([{"semi": 600, "bold": 700, "med": 500, "reg": 400}[kind]])
            except Exception: pass
        FONTS[k] = f
    return FONTS[k]

# ---------- stage + window ----------
def rrect_mask(size, r, scale=1):
    m = Image.new("L", (size[0] * scale, size[1] * scale), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, m.size[0] - 1, m.size[1] - 1], r * scale, fill=255)
    return m.resize(size, Image.LANCZOS) if scale > 1 else m

def make_stage():
    """The 2x stage (3840x2160): cream background, soft shadow, window frame with a clean title bar."""
    S = 2
    st = Image.new("RGB", (W * S, H * S), STAGE)
    # gentle vignette
    v = Image.new("L", (W // 8, H // 8), 0); d = ImageDraw.Draw(v)
    d.ellipse([-W // 16, -H // 16, W // 8 + W // 16, H // 8 + H // 16], fill=255)
    v = v.filter(ImageFilter.GaussianBlur(14)).resize(st.size, Image.BILINEAR)
    st = Image.composite(st, Image.new("RGB", st.size, (233, 230, 218)), v)
    ww, wh = 1440 * S, (900 + BAR) * S
    sh = Image.new("L", (st.size[0], st.size[1]), 0)
    ImageDraw.Draw(sh).rounded_rectangle([WX * S, (WY + 18) * S, WX * S + ww, WY * S + wh + 26 * S], 26 * S, fill=110)
    sh = sh.resize((W // 4, H // 4), Image.BILINEAR).filter(ImageFilter.GaussianBlur(10)).resize(st.size, Image.BILINEAR)
    st = Image.composite(Image.new("RGB", st.size, (40, 52, 58)), st, sh)
    frame = Image.new("RGB", (ww, wh), (250, 249, 245))
    d = ImageDraw.Draw(frame)
    d.rectangle([0, 0, ww, BAR * S], fill=(236, 234, 226))
    for k, c in enumerate([(214, 208, 190)] * 3):
        d.ellipse([(18 + k * 22) * S, 12 * S, (30 + k * 22) * S, 24 * S], fill=c)
    pill_w = 520 * S; px = (ww - pill_w) // 2
    d.rounded_rectangle([px, 7 * S, px + pill_w, 29 * S], 11 * S, fill=(248, 247, 242))
    f = font("med", 13 * S); t = SITE_ADDR; tw = d.textlength(t, font=f)
    d.text((px + (pill_w - tw) / 2, 18 * S), t, font=f, fill=(96, 110, 116), anchor="lm")
    m = rrect_mask((ww, wh), 14 * S)
    st.paste(frame, (WX * S, WY * S), m)
    cmask = Image.new("L", (1440 * S, 900 * S), 255)
    corner = rrect_mask((1440 * S, 900 * S + 40 * S), 14 * S).crop((0, 40 * S, 1440 * S, 940 * S))
    return st, corner

class Scenes:
    """Caches the stage with a given screenshot pasted into the window."""
    def __init__(self, film_dir, stage, cmask):
        self.dir, self.stage, self.cmask, self.cache = film_dir, stage, cmask, {}
    def get(self, fr):
        key = fr["f"]
        if key in self.cache: return self.cache[key]
        im = Image.open(os.path.join(self.dir, key)).convert("RGB")
        if im.size != (2880, 1800): im = im.resize((2880, 1800), Image.LANCZOS)
        for x, y, w, h in fr.get("blur", []):
            b = [max(0, int(2 * x) - 6), max(0, int(2 * y) - 6), min(2880, int(2 * (x + w)) + 6), min(1800, int(2 * (y + h)) + 6)]
            if b[2] - b[0] < 4 or b[3] - b[1] < 4: continue
            reg = im.crop(b); r = max(8, min(reg.size) * 0.45)
            im.paste(reg.resize((max(1, reg.size[0] // 6), max(1, reg.size[1] // 6)), Image.BILINEAR).filter(ImageFilter.GaussianBlur(r / 6)).resize(reg.size, Image.BILINEAR), b[:2])
        sc = self.stage.copy(); sc.paste(im, (CX0 * 2, CY0 * 2), self.cmask)
        if len(self.cache) > 6: self.cache.pop(next(iter(self.cache)))
        self.cache[key] = sc
        return sc

# ---------- camera, cursor ----------
class Track:
    """Eased transitions between camera states (z, x, y on the stage); a new move starts from wherever the last one is."""
    def __init__(self, keys, default):
        self.segs = []
        for k in sorted(keys, key=lambda k: k["t"]):
            s0 = self.at(k["t"], default)
            self.segs.append((k["t"], max(k["dur"], 1e-3), s0, k["v"]))
        self.default = default
    def at(self, t, default=None):
        s = default if default is not None else self.default
        for t0, d, a, b in self.segs:
            if t < t0: break
            p = ease3((t - t0) / d)
            s = (math.exp(lerp(math.log(a[0]), math.log(b[0]), p)), lerp(a[1], b[1], p), lerp(a[2], b[2], p))
        return s

def cam_keys(tl):
    out = []
    for c in tl["cams"]:
        z = c["z"]; x, y = CX0 + c["cx"], CY0 + c["cy"]
        k = min(1, max(0, (1.3 - z) / 0.3))          # near z=1 the whole window stays centred
        x, y = lerp(x, W / 2, k), lerp(y, H / 2, k)
        x = min(max(x, W / 2 / z), W - W / 2 / z); y = min(max(y, H / 2 / z), H - H / 2 / z)
        out.append(dict(t=c["t"], dur=c["dur"], v=(z, x, y)))
    return out

def cursor_at(tl, t):
    x, y = CX0 + 880, CY0 + 570
    for c in tl["curs"]:
        if t < c["t"]: break
        p = ease3((t - c["t"]) / max(c["dur"], 1e-3))
        x0, y0, x1, y1 = CX0 + c["x0"], CY0 + c["y0"], CX0 + c["x1"], CY0 + c["y1"]
        dx, dy = x1 - x0, y1 - y0; L = math.hypot(dx, dy) or 1
        mx, my = (x0 + x1) / 2 - dy / L * L * 0.12, (y0 + y1) / 2 + dx / L * L * 0.12   # a gentle curve
        x = (1 - p) ** 2 * x0 + 2 * (1 - p) * p * mx + p * p * x1
        y = (1 - p) ** 2 * y0 + 2 * (1 - p) * p * my + p * p * y1
    return x, y

def cursor_alpha(tl, t):
    a = 1.0
    for v in tl["vis"]:
        if t < v["t"]: break
        p = min(1, (t - v["t"]) / 0.25)
        a = lerp(1 - v["on"], float(v["on"]), p) if True else a
    return a

def make_cursor():
    S = 4
    pts = [(0, 0), (0, 31), (8, 24), (13.5, 36), (19, 33.5), (13.8, 22.2), (24, 22)]
    im = Image.new("RGBA", (34 * S, 46 * S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    sh = [(x * S + 6 + 2 * S, y * S + 6 + 3 * S) for x, y in pts]
    d.polygon(sh, fill=(0, 0, 0, 90)); im = im.filter(ImageFilter.GaussianBlur(2.2 * S))
    d = ImageDraw.Draw(im); P = [(x * S + 6, y * S + 6) for x, y in pts]
    d.polygon(P, fill=TEAL + (255,)); inner = [(x * S + 6, y * S + 6) for x, y in [(2.3, 5.2), (2.3, 26), (8.6, 20.3), (14.2, 32.5), (16.6, 31.4), (11.2, 19.8), (19.3, 19.7)]]
    d.polygon(inner, fill=(255, 255, 255, 255))
    return im.resize((34, 46), Image.LANCZOS)

def ring(r, a, width=4):
    S = 3; sz = int(2 * r + 2 * width + 6)
    im = Image.new("RGBA", (sz * S, sz * S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    c = sz * S / 2
    d.ellipse([c - r * S, c - r * S, c + r * S, c + r * S], outline=GOLD + (int(255 * a),), width=width * S)
    d.ellipse([c - r * .45 * S, c - r * .45 * S, c + r * .45 * S, c + r * .45 * S], fill=GOLD + (int(110 * a),))
    return im.resize((sz, sz), Image.LANCZOS)

# ---------- captions ----------
def caption_chunks(lines, offset):
    """Split each voice line into caption rows of up to ~46 characters; give every word its moment."""
    rows = []
    for i, ln in enumerate(lines):
        words = []
        for m in re.finditer(r"\[([^\]]+)\]|(\S+)", ln["cap"]):
            if m.group(1): words += [(w, True) for w in m.group(1).split()]
            else:
                w = m.group(2); key = False
                words.append((w, key))
        # fix punctuation glued after a bracket: "[skip it]." -> keep '.' with previous word
        fixed = []
        for w, k in words:
            if fixed and re.fullmatch(r"[.,;:!?]+", w): fixed[-1] = (fixed[-1][0] + w, fixed[-1][1]); continue
            fixed.append((w, k))
        words = fixed
        chunks, cur = [], []
        for w in words:
            cur.append(w); txt = " ".join(x[0] for x in cur)
            if len(txt) > 40 and (re.search(r"[.,?!]$", w[0]) or len(txt) > 46):
                chunks.append(cur); cur = []
        if cur:
            if chunks and len(" ".join(x[0] for x in cur)) < 12 and len(" ".join(x[0] for x in chunks[-1] + cur)) < 56: chunks[-1] += cur
            else: chunks.append(cur)
        total = sum(len(w) + 1 for w, _ in words)
        t0, d = offset + ln["t"], ln["d"]; acc = 0
        nxt = offset + lines[i + 1]["t"] if i + 1 < len(lines) else t0 + d + 0.8
        for j, ch in enumerate(chunks):
            start = t0 + d * acc / total; times = []
            for w, k in ch: times.append(t0 + d * acc / total * 0.98); acc += len(w) + 1
            end = t0 + d * acc / total if j + 1 < len(chunks) else nxt - 0.05
            rows.append(dict(words=ch, times=times, start=start - 0.05, end=end))
    return rows

class Captions:
    def __init__(self, rows):
        self.rows, self.f = rows, font("semi", 40)
        for r in self.rows:
            sp = self.f.getlength(" "); ws = [self.f.getlength(w) for w, _ in r["words"]]
            r["ws"], r["width"] = ws, sum(ws) + sp * (len(ws) - 1)
    def draw(self, frame, t):
        for r in self.rows:
            if not (r["start"] <= t < r["end"] + 0.12): continue
            a_box = min(1, (t - r["start"]) / 0.15) * min(1, (r["end"] + 0.12 - t) / 0.12)
            sp = self.f.getlength(" "); ph = 70; full = r["width"] + 64; x0, y0 = (W - full) / 2, 1004 - ph / 2
            # the pill grows from the left as words appear, and ends centred under the picture
            shown, acc = 0.0, 0.0
            for wd, tw in zip(r["ws"], r["times"]):
                q = ease(min(1, max(0, (t - tw + 0.12) / 0.18)))
                if q > 0: shown = acc + wd * q
                acc += wd + sp
            pw = min(full, shown + 64)
            ov = Image.new("RGBA", (int(full) + 2, ph + 2), (0, 0, 0, 0)); d = ImageDraw.Draw(ov)
            d.rounded_rectangle([0, 0, max(ph, int(pw)), ph], ph // 2, fill=(16, 44, 56, int(236 * a_box)), outline=CREAM + (int(70 * a_box),), width=2)
            x = 32
            for (w, key), wd, tw in zip(r["words"], r["ws"], r["times"]):
                p = min(1, max(0, (t - tw) / 0.14)) * a_box
                if p > 0:
                    d.text((x, ph / 2 + 2 + 7 * (1 - ease(p / max(a_box, 1e-3)))), w, font=self.f, anchor="lm",
                           fill=(GOLD if key else CREAM) + (int(255 * p),))
                x += wd + sp
            frame.alpha_composite(ov, (int(x0), int(y0)))

# ---------- opening (the dove draws itself in gold) and end card ----------
def dove_field(h):
    im = Image.open(os.path.join(ROOT, "site/brand/Peogen-logo.png")).convert("RGBA")
    im = im.resize((round(im.size[0] * h / im.size[1]), h), Image.LANCZOS)
    a = np.array(im.split()[3]); m = a > 60
    Hh, Ww = m.shape; dist = np.full(m.shape, -1.0); seen = np.zeros(m.shape, bool)
    # each connected stroke is drawn from its left-most point; all strokes finish together
    for sy, sx in zip(*np.nonzero(m)):
        if seen[sy, sx]: continue
        comp, q = [], deque()
        # find the component, then its left-most pixel
        q.append((sy, sx)); seen[sy, sx] = True
        while q:
            y, x = q.popleft(); comp.append((y, x))
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                ny, nx = y + dy, x + dx
                if 0 <= ny < Hh and 0 <= nx < Ww and m[ny, nx] and not seen[ny, nx]: seen[ny, nx] = True; q.append((ny, nx))
        start = min(comp, key=lambda p: (p[1], p[0]))
        dloc = {start: 0}; q = deque([start])
        while q:
            y, x = q.popleft()
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
                ny, nx = y + dy, x + dx
                if 0 <= ny < Hh and 0 <= nx < Ww and m[ny, nx] and (ny, nx) not in dloc:
                    dloc[(ny, nx)] = dloc[(y, x)] + (1.414 if dx and dy else 1); q.append((ny, nx))
        mx = max(dloc.values()) or 1
        for (y, x), v in dloc.items(): dist[y, x] = v / mx
    return a.astype(np.float32) / 255, dist

class Cards:
    def __init__(self, tl):
        self.tl = tl; self.alpha, self.dist = dove_field(250)
        g = Image.new("RGB", (W, H), TEAL)
        glow = Image.new("L", (W // 8, H // 8), 0); ImageDraw.Draw(glow).ellipse([W // 16 - 70, H // 16 - 60, W // 16 + 70, H // 16 + 50], fill=120)
        glow = glow.filter(ImageFilter.GaussianBlur(18)).resize((W, H), Image.BILINEAR)
        self.bg = Image.composite(Image.new("RGB", (W, H), TEAL2), g, glow)
        self.logo = Image.open(os.path.join(ROOT, "site/brand/Spirit-of-Islam-Logo.png")).convert("RGBA")
        self.dove = Image.open(os.path.join(ROOT, "site/brand/Peogen-logo.png")).convert("RGBA")

    def text(self, im, xy, s, f, fill, a, anchor="mm", spacing=0):
        ov = Image.new("RGBA", im.size, (0, 0, 0, 0)); d = ImageDraw.Draw(ov)
        if spacing:
            tw = sum(f.getlength(c) for c in s) + spacing * (len(s) - 1); x = xy[0] - tw / 2 if anchor[0] == "m" else xy[0]
            for c in s: d.text((x, xy[1]), c, font=f, fill=fill + (int(255 * a),), anchor="l" + anchor[1]); x += f.getlength(c) + spacing
        else: d.text(xy, s, font=f, fill=fill + (int(255 * a),), anchor=anchor)
        im.alpha_composite(ov)

    def opening(self, t):
        im = self.bg.convert("RGBA")
        p = (t - 0.15) / 1.25
        lead = np.clip((p - self.dist) / 0.06, 0, 1) * (self.dist >= 0)
        fill = ease((t - 1.25) / 0.45)
        a = self.alpha * np.maximum(lead, fill)
        glow = self.alpha * np.clip(1 - np.abs(p - self.dist) / 0.05, 0, 1) * (self.dist >= 0) * (1 - fill)
        rgb = np.zeros(a.shape + (4,), np.uint8)
        rgb[..., 0], rgb[..., 1], rgb[..., 2] = GOLD
        rgb[..., 3] = np.clip(a * 255, 0, 255)
        d = Image.fromarray(rgb, "RGBA"); gl = Image.fromarray(np.uint8(np.clip(glow * 255, 0, 255)), "L").filter(ImageFilter.GaussianBlur(5))
        gimg = Image.new("RGBA", d.size, (255, 246, 200, 0)); gimg.putalpha(gl)
        x, y = (W - d.size[0]) // 2, 250 - 20
        im.alpha_composite(gimg, (x, y)); im.alpha_composite(d, (x, y))
        k = ease((t - 1.0) / 0.5); self.text(im, (W / 2, 590 + 10 * (1 - k)), f"HOW TO USE THE WEBSITE  ·  {self.tl['n']} OF 8", font("semi", 24), GOLD, k, spacing=3)
        k = ease((t - 1.25) / 0.55); self.text(im, (W / 2, 668 + 14 * (1 - k)), self.tl["title"], font("cita", 78), CREAM, k)
        return im

    def ending(self, t, total):
        im = self.bg.convert("RGBA")
        k = ease(t / 0.6)
        last = self.tl["n"] == 8
        dv = self.dove.resize((150, round(150 * self.dove.size[1] / self.dove.size[0])), Image.LANCZOS)
        lg = self.logo.resize((640, round(640 * self.logo.size[1] / self.logo.size[0])), Image.LANCZOS)
        lx = 170 if not last else (W - 640) // 2
        for img, xy in ((dv, (lx, 330)), (lg, (lx, 500))):
            a = img.split()[3].point(lambda v: int(v * k)); img = img.copy(); img.putalpha(a); im.alpha_composite(img, xy)
        self.text(im, (lx, 610), SITE_ADDR, font("med", 32), CREAM, k * 0.85, anchor="lm")
        if last:
            k2 = ease((t - 0.3) / 0.6); self.text(im, (W / 2, 760 + 12 * (1 - k2)), "You're all set", font("cita", 70), GOLD, k2)
            return im
        nxt = plan.VIDEOS[self.tl["n"]]
        k2 = ease((t - 0.25) / 0.6); ox = 40 * (1 - k2)
        card = Image.new("RGBA", (660, 330), (0, 0, 0, 0)); d = ImageDraw.Draw(card)
        d.rounded_rectangle([0, 0, 659, 329], 26, fill=TEAL2 + (int(255 * k2),), outline=GOLD + (int(150 * k2),), width=2)
        self.text(card, (48, 66), f"UP NEXT  ·  {nxt['n']} OF 8", font("semi", 22), GOLD, k2, anchor="lm")
        tf = font("cita", 46); words, row, rows = nxt["title"].split(), "", []
        for w in words:
            if tf.getlength((row + " " + w).strip()) > 560: rows.append(row); row = w
            else: row = (row + " " + w).strip()
        rows.append(row)
        for i, r in enumerate(rows[:2]): self.text(card, (48, 130 + i * 56), r, tf, CREAM, k2, anchor="lm")
        # countdown ring with a play sign, and the Play now button
        S = 3; rr = Image.new("RGBA", (90 * S, 90 * S), (0, 0, 0, 0)); rd = ImageDraw.Draw(rr)
        rd.ellipse([6 * S, 6 * S, 84 * S, 84 * S], outline=CREAM + (int(60 * k2),), width=5 * S)
        frac = max(0.0, 1 - max(0, t - 0.6) / max(0.1, total - 0.6))
        rd.arc([6 * S, 6 * S, 84 * S, 84 * S], -90, -90 + 360 * frac, fill=GOLD + (int(255 * k2),), width=5 * S)
        rd.polygon([(37 * S, 30 * S), (37 * S, 60 * S), (61 * S, 45 * S)], fill=CREAM + (int(255 * k2),))
        card.alpha_composite(rr.resize((90, 90), Image.LANCZOS), (44, 218))
        bw = font("semi", 28).getlength("Play now") + 64
        d = ImageDraw.Draw(card); d.rounded_rectangle([160, 236, 160 + bw, 290], 27, fill=GOLD + (int(255 * k2),))
        self.text(card, (160 + bw / 2, 263), "Play now", font("semi", 28), TEAL, k2)
        im.alpha_composite(card, (int(1110 + ox), 375))
        return im

# ---------- audio ----------
def read_wav(p):
    with wave.open(p) as w:
        sr, n, ch = w.getframerate(), w.getnframes(), w.getnchannels()
        x = np.frombuffer(w.readframes(n), np.int16).astype(np.float32) / 32768
    if ch > 1: x = x.reshape(-1, ch).mean(1)
    if sr != 48000: x = np.interp(np.arange(0, len(x), sr / 48000), np.arange(len(x)), x)
    return x

def make_audio(tl, vo, total, out):
    sr = 48000; n = int(total * sr) + sr
    voice = np.zeros(n, np.float32)
    for ln in tl["lines"]:
        x = read_wav(os.path.join(vo, ln["stem"] + ".wav")); s = int((plan.BODY_START + ln["t"]) * sr)
        voice[s:s + len(x)] += x[:max(0, n - s)]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", f"anoisesrc=color=pink:amplitude=0.5:seed=11:duration={total + 1}:sample_rate={sr}",
                    "-f", "lavfi", "-i", f"anoisesrc=color=brown:amplitude=0.5:seed=5:duration={total + 1}:sample_rate={sr}",
                    "-filter_complex", "[0]highpass=f=180,lowpass=f=1400,lowpass=f=1400[a];[1]highpass=f=60,lowpass=f=320[b];[a][b]amix=inputs=2:weights=0.55 1[m]",
                    "-map", "[m]", "-ac", "1", out + ".bed.wav"], check=True)
    bed = read_wav(out + ".bed.wav")[:n]; bed = np.pad(bed, (0, n - len(bed)))
    bed /= (np.sqrt(np.mean(bed ** 2)) + 1e-9)
    t = np.arange(n) / sr
    slow = 1 + 0.25 * np.sin(2 * np.pi * t / 9.0) + 0.15 * np.sin(2 * np.pi * t / 5.3 + 1)      # a slow breath, like air in a room
    body0, body1 = plan.BODY_START + 0.6, plan.BODY_START + tl["body_end"] - 0.3
    lvl_db = np.where(t < body0, -30, np.where(t > body1, -31, -41)).astype(np.float32)
    lvl_db = np.convolve(lvl_db, np.ones(sr) / sr, mode="same")                                  # 1 s ramps
    env = 10 ** (lvl_db / 20) * slow * np.clip(t / 0.8, 0, 1) * np.clip((total - t) / 1.3, 0, 1)
    mix = voice + bed * env
    mix = mix[:int(total * sr)]
    peak = np.max(np.abs(mix)); mix = mix / peak * 0.95 if peak > 0.95 else mix
    with wave.open(out + ".mix.wav", "w") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((mix * 32767).astype(np.int16).tobytes())
    os.remove(out + ".bed.wav")
    return out + ".mix.wav"

# ---------- main ----------
def render(film_dir, vo, out_dir):
    tl = json.load(open(os.path.join(film_dir, "timeline.json")))
    name = tl["name"]; os.makedirs(out_dir, exist_ok=True)
    E = plan.BODY_START + tl["body_end"]; total = E + plan.END
    stage, cmask = make_stage(); scenes = Scenes(film_dir, stage, cmask)
    frames = sorted(tl["frames"], key=lambda f: f["t"]); ft = [f["t"] for f in frames]
    track = Track(cam_keys(tl), (1.0, W / 2, H / 2))
    caps = Captions(caption_chunks(tl["lines"], plan.BODY_START)); cards = Cards(tl)
    cur = make_cursor(); spots = tl["spots"]
    audio = make_audio(tl, vo, total, os.path.join(out_dir, name))
    master = os.path.join(out_dir, name + "-1080p.mp4")
    enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                            "-i", audio, "-c:v", "libx264", "-preset", "slow", "-crf", "18", "-profile:v", "high", "-pix_fmt", "yuv420p",
                            "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", "-shortest", master], stdin=subprocess.PIPE)
    sheet, poster = [], None
    nfr = int(round(total * FPS)); import bisect
    for i in range(nfr):
        T = i / FPS; b = T - plan.BODY_START
        if T < plan.OPEN - 0.4: img = cards.opening(T)
        else:
            k = bisect.bisect_right(ft, b) - 1; fr = frames[max(0, k)]
            sc = scenes.get(fr)
            z, cx, cy = track.at(b)
            box = (2 * (cx - W / 2 / z), 2 * (cy - H / 2 / z), 2 * (cx + W / 2 / z), 2 * (cy + H / 2 / z))
            img = sc.resize((W, H), Image.BICUBIC, box=box, reducing_gap=1.5)
            if fr["kind"] == "fade" and k > 0 and b - fr["t"] < 0.25:
                prev = scenes.get(frames[k - 1]).resize((W, H), Image.BICUBIC, box=box, reducing_gap=1.5)
                img = Image.blend(prev, img, ease((b - fr["t"]) / 0.25))
            img = img.convert("RGBA")
            o = lambda x, y: ((x - cx) * z + W / 2, (y - cy) * z + H / 2)
            # spotlight: dim what is not in focus
            sa, srect = 0.0, None
            for s in spots:
                if b < s["t"]: break
                p = ease((b - s["t"]) / max(s["dur"], 1e-3)); sa, srect = (p if s["r"] else 1 - p) * 0.42, s["r"] or srect
            if sa > 0.01 and srect:
                x0, y0 = o(CX0 + srect[0] - 14, CY0 + srect[1] - 14); x1, y1 = o(CX0 + srect[0] + srect[2] + 14, CY0 + srect[1] + srect[3] + 14)
                m = Image.new("L", (W // 4, H // 4), int(255 * sa)); ImageDraw.Draw(m).rounded_rectangle([x0 / 4, y0 / 4, x1 / 4, y1 / 4], 4, fill=0)
                m = m.filter(ImageFilter.GaussianBlur(5)).resize((W, H), Image.BILINEAR)
                img = Image.composite(Image.new("RGBA", (W, H), (10, 25, 32, 255)), img, m)
            for c in tl["clicks"]:
                dt = b - c["t"]
                if 0 <= dt < 0.6:
                    p = dt / 0.6; r = 12 + 34 * ease(p) * max(1, z * 0.8)
                    rg = ring(r, 1 - p); x, y = o(CX0 + c["x"], CY0 + c["y"])
                    img.alpha_composite(rg, (int(x - rg.size[0] / 2), int(y - rg.size[1] / 2)))
            ca = cursor_alpha(tl, b)
            if ca > 0.01:
                x, y = o(*cursor_at(tl, b)); s = 0.95 + 0.22 * (z - 1)
                press = sum(max(0, 1 - abs(b - c["t"]) / 0.12) for c in tl["clicks"]) * 0.12
                cs = cur.resize((max(1, int(34 * s * (1 - press))), max(1, int(46 * s * (1 - press)))), Image.LANCZOS)
                if ca < 1: cs.putalpha(cs.split()[3].point(lambda v: int(v * ca)))
                img.alpha_composite(cs, (int(x - 6 * s), int(y - 6 * s)))
            if T < plan.OPEN:
                img = Image.blend(cards.opening(T), img, ease((T - (plan.OPEN - 0.4)) / 0.4))
            caps.draw(img, T)
            if T > E - 0.5:
                img = Image.blend(img, cards.ending(max(0, T - (E - 0.5)), plan.END + 0.5), ease((T - (E - 0.5)) / 0.5))
        rgb = img.convert("RGB")
        enc.stdin.write(rgb.tobytes())
        if i % int(FPS * 1.5) == 0: sheet.append(rgb.resize((480, 270), Image.BILINEAR))
        if poster is None and T >= plan.BODY_START + tl["lines"][min(1, len(tl["lines"]) - 1)]["t"] + 0.6: poster = rgb.copy()
    enc.stdin.close(); assert enc.wait() == 0
    # web copy, 1280x720, aiming for 2-4 MB
    web = os.path.join(out_dir, name + ".mp4")
    for crf in (25, 28, 31):
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", master, "-vf", "scale=1280:720:flags=lanczos", "-c:v", "libx264", "-preset", "slow",
                        "-crf", str(crf), "-maxrate", "900k", "-bufsize", "1800k", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "96k",
                        "-movflags", "+faststart", web], check=True)
        if os.path.getsize(web) <= 4 * 1024 * 1024: break
    (poster or rgb).resize((960, 540), Image.LANCZOS).save(os.path.join(out_dir, name + ".webp"), quality=82)
    cols = 6; sh = Image.new("RGB", (480 * cols, 270 * math.ceil(len(sheet) / cols)), (0, 0, 0))
    for k, im in enumerate(sheet): sh.paste(im, ((k % cols) * 480, (k // cols) * 270))
    sh.save(os.path.join(out_dir, name + "-sheet.jpg"), quality=78)
    os.remove(audio)
    print(f"{name}: {total:.1f}s, master {os.path.getsize(master) / 1e6:.1f} MB, web {os.path.getsize(web) / 1e6:.1f} MB")

if __name__ == "__main__":
    a = sys.argv[1:]
    FONT_JAKARTA = a[a.index("--fonts") + 1] if "--fonts" in a else "/tmp/PlusJakartaSans.ttf"
    render(a[0], a[1], a[2])
