"""Remakes the two app videos without a fixed number of issues, keeping every other frame, the look and the voice.

    python3 patch_app.py soi-intro       <in.mp4> <out.mp4> <fonts dir> [<review dir>]
    python3 patch_app.py guide-2-offline <in.mp4> <out.mp4> <fonts dir> [<review dir>]

The videos were rendered once and their source is gone, so the parts that named a number are drawn again on
the frames, in the same fonts (Cita Pro, Plus Jakarta Sans), colours and animation:
  soi-intro        headline "133+ issues" -> "All the issues"; callout "133+ issues · and growing" ->
                   "All the issues · and growing" (a touch smaller, to fit the pill); the caption is drawn again for the new words; the voice drops
                   "over 133" ("Every issue since 2013, and growing, right in your pocket, even offline.") and the
                   time it saves goes into the pauses that follow, so the pictures keep their timing;
                   the Saved screen line "133 issues · 133 downloaded" -> "All the issues are on this phone".
  guide-2-offline  "133+ ISSUES WORK OFFLINE" -> "ALL THE ISSUES WORK OFFLINE"; the same Saved screen line.
How a line is redrawn: the background under it is rebuilt from the pixels around it, and the new words are laid
over it with the opacity, blur and slide that the old words had in that frame (measured against a still where
they stand still). The callout and the phone screen move with the frame they are in (matched each frame).
Fonts dir holds CitaPro-Regular.otf and plus-jakarta-sans-latin-<weight>-normal.woff2."""
import json, os, subprocess, sys
import numpy as np
import cv2
from PIL import Image, ImageDraw, ImageFont

W, H, FPS = 720, 1280, 30


def font(fdir, kind, size, weight=500):
    p = os.path.join(fdir, "CitaPro-Regular.otf") if kind == "cita" else os.path.join(fdir, f"plus-jakarta-sans-latin-{weight}-normal.woff2")
    return ImageFont.truetype(p, size)


# ---------------------------------------------------------------- pictures of text (coverage 0..1, colour per pixel)
def draw_runs(runs, scale=4, pad=40):
    """runs: list of (x, baseline_y, text, ImageFont at scale, rgb, track_px_at_scale). Returns coverage and colour
    images in frame coordinates (W x H)."""
    cov = Image.new("L", (W * scale, H * scale), 0)
    col = np.zeros((H, W, 3), np.float32)
    covs = []
    for x, by, text, f, rgb, track in runs:
        one = Image.new("L", (W * scale, H * scale), 0)
        d = ImageDraw.Draw(one)
        cx = x * scale
        for ch in text:
            d.text((cx, by * scale), ch, font=f, fill=255, anchor="ls")
            cx += f.getlength(ch) + track
        a = np.asarray(one.resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
        covs.append((a, np.array(rgb, np.float32)))
    tot = np.zeros((H, W), np.float32)
    for a, rgb in covs:
        col += a[..., None] * rgb
        tot += a
    colr = np.where(tot[..., None] > 1e-4, col / np.maximum(tot, 1e-4)[..., None], 0)
    return np.clip(tot, 0, 1), colr


def text_width(text, f, track=0):
    return sum(f.getlength(ch) + track for ch in text) - track


# ---------------------------------------------------------------- background under a box, from the pixels around it
def bgfit(a, box, ring=8, skip=None):
    x0, y0, x1, y1 = box
    X0, Y0, X1, Y1 = max(0, x0 - ring), max(0, y0 - ring), min(W, x1 + ring), min(H, y1 + ring)
    yy, xx = np.mgrid[Y0:Y1, X0:X1]
    m = ~((xx >= x0) & (xx < x1) & (yy >= y0) & (yy < y1))
    if skip is not None:
        m &= ~skip[Y0:Y1, X0:X1]

    def feats(x, y):
        x = (x - x0) / max(1, x1 - x0); y = (y - y0) / max(1, y1 - y0)
        return np.stack([np.ones_like(x), x, y, x * x, y * y, x * y, x ** 3, y ** 3], -1)
    A = feats(xx[m].astype(np.float64), yy[m].astype(np.float64))
    gy, gx = np.mgrid[y0:y1, x0:x1]
    B = feats(gx.astype(np.float64), gy.astype(np.float64))
    v = a[Y0:Y1, X0:X1][m].astype(np.float64)
    coef, *_ = np.linalg.lstsq(A, v, rcond=None)
    return (B @ coef).astype(np.float32)


def blur_shift(img, sigma, dx, dy):
    out = img
    if sigma > 0.05:
        out = cv2.GaussianBlur(out, (0, 0), sigma)
    if dx or dy:
        M = np.float32([[1, 0, dx], [0, 1, dy]])
        out = cv2.warpAffine(out, M, (out.shape[1], out.shape[0]), flags=cv2.INTER_LINEAR, borderValue=0)
    return out


# ---------------------------------------------------------------- how a line of text stands in a frame
class Line:
    """The old words in `box`, as they stand still in the reference frame `ref`: their coverage and colour."""

    def __init__(self, ref, box, search_dx=0, ring=8):
        self.box, self.sdx, self.ring = box, search_dx, ring
        self.dys = range(-4, 15)
        x0, y0, x1, y1 = box
        a = ref.astype(np.float32)
        bg = bgfit(a, box, ring)
        r = a[y0:y1, x0:x1]
        diff = r - bg
        n = np.linalg.norm(diff, axis=2)
        self.cov = np.clip(n / max(1e-3, np.percentile(n, 99.7)), 0, 1)
        k = self.cov > 0.6
        # colour of the words: the pixels that are fully covered; spread outwards for the edges
        colr = np.where(k[..., None], r, 0)
        wsum = cv2.GaussianBlur(k.astype(np.float32), (0, 0), 3) + 1e-6
        self.col = cv2.GaussianBlur(colr, (0, 0), 3) / wsum[..., None]

    def fit(self, frame):
        """Opacity, blur, sideways and up/down offset of the old words in this frame (alpha 0 = not there)."""
        x0, y0, x1, y1 = self.box
        a = frame.astype(np.float32)
        bg = bgfit(a, self.box, self.ring)
        d = np.linalg.norm(a[y0:y1, x0:x1] - bg, axis=2)
        k = np.linalg.norm(self.col - bg, axis=2)
        best = (1e18, 0, 0, 0, 0)
        dxs = range(-self.sdx, self.sdx + 1, 2) if self.sdx else [0]
        for sx in dxs:
            for dy in self.dys:
                for sg in (0, 0.8, 1.6, 2.5, 3.5, 5, 7):
                    t = blur_shift(self.cov, sg, sx, dy) * k
                    tt = float((t * t).sum())
                    if tt < 1e-6:
                        continue
                    al = max(0.0, min(1.2, float((t * d).sum()) / tt))
                    e = float(((d - al * t) ** 2).sum())
                    if e < best[0]:
                        best = (e, al, sg, sx, dy)
        base = float((d * d).sum()) + 1e-6
        return dict(alpha=best[1] if best[0] < 0.6 * base else 0.0, sigma=best[2], dx=best[3], dy=best[4], bg=bg)


def lay(frame, box, bg, cov, colr, alpha, sigma, dy, ring_cov=None):
    """Rebuild the background of `box`, then lay the new words (full-frame coverage/colour) over it."""
    x0, y0, x1, y1 = box
    out = frame.astype(np.float32).copy()
    out[y0:y1, x0:x1] = bg
    if alpha > 0.005:
        c = blur_shift(cov[y0:y1, x0:x1], sigma, 0, dy) * min(alpha, 1.0)
        cc = blur_shift(colr[y0:y1, x0:x1], sigma * 0.5, 0, dy)
        out[y0:y1, x0:x1] = bg + c[..., None] * (cc - bg)
    return out


def fill_mask(a, box, m):
    """Fill the pixels of `m` (bool, box-sized) in float frame `a` with a smooth fit of the box's other pixels."""
    x0, y0, x1, y1 = box
    seg = a[y0:y1, x0:x1]
    yy, xx = np.mgrid[0:y1 - y0, 0:x1 - x0]
    X, Y = xx / (x1 - x0), yy / (y1 - y0)
    F = np.stack([np.ones_like(X), X, Y, X * X, Y * Y, X * Y, X ** 3, Y ** 3, X * X * Y, X * Y * Y], -1)
    keep = ~m
    coef, *_ = np.linalg.lstsq(F[keep], seg[keep].astype(np.float64), rcond=None)
    fill = np.clip(F @ coef, 0, 255).astype(np.float32)
    w = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.5)[..., None]
    a[y0:y1, x0:x1] = seg * (1 - w) + fill * w
    return a


def isotonic(v, increasing=True):
    """Closest non-decreasing (or non-increasing) sequence (pool adjacent violators)."""
    v = [float(x) for x in (v if increasing else [-x for x in v])]
    blocks = []
    for x in v:
        blocks.append([x, 1])
        while len(blocks) > 1 and blocks[-2][0] > blocks[-1][0]:
            a, b = blocks.pop(), blocks.pop()
            blocks.append([(a[0] * a[1] + b[0] * b[1]) / (a[1] + b[1]), a[1] + b[1]])
    out = [m for m, c in blocks for _ in range(c)]
    return out if increasing else [-x for x in out]


def fade_table(line, frames, t0, t1, fade_in):
    """The old words' opacity (1 = as they rest), blur and slide through a fade, from the frames in [t0, t1] where
    nothing else passes through them; one frame of fade beyond those, then nothing."""
    rows = [(n, line.fit(fr)) for n, fr in frames(t0, t1)]
    rest = np.median([p["alpha"] for _, p in (rows[-3:] if fade_in else rows[:3])])
    tab = {n: (min(1.0, p["alpha"] / rest), p["sigma"], p["dy"], round(p["alpha"], 2)) for n, p in rows}
    if fade_in:
        n0 = rows[0][0]
        a, s, d, _ = tab[n0]; a2, _, d2, _ = tab[rows[1][0]]
        for j in (1, 2, 3):
            tab[n0 - j] = (a * 0.45 ** j, min(7, s + 1.5 * j), d + j * (d - d2), None)
    else:
        n1 = rows[-1][0]
        a, s, d, _ = tab[n1]; a0, _, d0, _ = tab[rows[-2][0]]
        for j in (1, 2):
            tab[n1 + j] = (a * 0.3 ** j, min(7, s + 1.5 * j), d + j * (d - d0), None)
    return tab


def lay_local(frame, box, cov_old, cov, colr, alpha, sigma, dy):
    """Like lay, but only the old words' own pixels are filled in (from around them), so whatever else passes
    through the box is kept; then the new words are laid over."""
    x0, y0, x1, y1 = box
    out = frame.copy()
    m = blur_shift(cov_old, sigma, 0, dy) > 0.04
    m = cv2.dilate(m.astype(np.uint8), np.ones((5, 5), np.uint8))
    full = np.zeros(frame.shape[:2], np.uint8); full[y0:y1, x0:x1] = m
    out = cv2.inpaint(out, full, 5, cv2.INPAINT_TELEA).astype(np.float32)
    if alpha > 0.005:
        c = blur_shift(cov[y0:y1, x0:x1], sigma, 0, dy) * min(alpha, 1.0)
        cc = blur_shift(colr[y0:y1, x0:x1], sigma * 0.5, 0, dy)
        bgl = out[y0:y1, x0:x1]
        out[y0:y1, x0:x1] = bgl + c[..., None] * (cc - bgl)
    return out


# ---------------------------------------------------------------- the phone's Saved screen: one line instead of two
class SavedScreen:
    """The Saved screen's header lines inside the phone. A first pass finds the screen in every frame of its windows
    (template match where it is whole; where it slides in or out, partly hidden, it is followed sideways from the
    frames next to it, with the motion blur of the slide). The second pass replaces the old words, and only them,
    with the new line."""

    def __init__(self, ref, lbox, fdir):
        self.lbox = lbox
        x0, y0, x1, y1 = lbox
        g = cv2.cvtColor(ref, cv2.COLOR_RGB2GRAY).astype(np.float32)
        self.tmpls = [((200, 448, 412, 603), g[448:603, 200:412].copy()), ((300, 448, 520, 603), g[448:603, 300:520].copy())]
        a = ref.astype(np.float32)
        bg = bgfit(a, lbox, 3)
        old = a[y0:y1, x0:x1]
        n = np.linalg.norm(old - bg, axis=2)
        cov = np.clip(n / max(1e-3, np.percentile(n, 99.7)), 0, 1)
        rows = np.where((cov > 0.35).any(1))[0]
        bands, s, p = [], rows[0], rows[0]
        for r in rows[1:]:
            if r - p > 3:
                bands.append((s, p + 1)); s = r
            p = r
        bands.append((s, p + 1))
        (l1t, l1b), (l2t, l2b) = bands[0], bands[-1]
        cols2 = np.where((cov[l2t:l2b] > 0.35).any(0))[0]
        cols1 = np.where((cov[l1t:l1b] > 0.35).any(0))[0]
        ink = old[cov > 0.85].mean(0)
        target = cols2[-1] - cols2[0] + 1
        size = 11.0
        for _ in range(12):
            f = font(fdir, "pj", size * 4, 500)
            bb = f.getbbox("All 133 issues are on this phone")
            size *= target / ((bb[2] - bb[0]) / 4)
        f = font(fdir, "pj", size * 4, 500)
        base1 = y0 + l1t - f.getbbox("A", anchor="ls")[1] / 4
        left = x0 + cols1[0] - f.getbbox("A", anchor="ls")[0] / 4
        cov_new, col_new = draw_runs([(left, base1, "All the issues are on this phone", f, tuple(ink), 0)])
        cn = cov_new[y0:y1, x0:x1]
        self.bg = bg
        self.new = bg + cn[..., None] * (col_new[y0:y1, x0:x1] - bg)
        self.old = old
        self.oldg = cv2.cvtColor(np.clip(old, 0, 255).astype(np.uint8), cv2.COLOR_RGB2GRAY).astype(np.float32)
        # where to replace: the old words and the new ones, a little wider
        self.mask = cv2.dilate(np.maximum((cov > 0.03).astype(np.float32), (cn > 0.03).astype(np.float32)), np.ones((7, 7), np.uint8))
        self.info = dict(size=round(size, 2), lines=[int(l1t), int(l2b)], colour=[round(float(c)) for c in ink])
        self.l1b_l2t = (int(l1b), int(l2t))
        self.track = {}

    # ---- pass 1: where is the screen in each frame
    def locate(self, g):
        best = (0, None, None)
        for tbox, tm in self.tmpls:
            for s in np.arange(0.9, 1.101, 0.02):
                t = cv2.resize(tm, None, fx=s, fy=s, interpolation=cv2.INTER_AREA)
                r = cv2.matchTemplate(g, t, cv2.TM_CCOEFF_NORMED)
                _, mx, _, loc = cv2.minMaxLoc(r)
                if mx > best[0]:
                    best = (mx, (s, loc), (tbox, tm))
        return best

    def whole(self, frame):
        """Matrix (lbox coords -> frame) where the screen is whole, else None."""
        g = cv2.cvtColor(frame, cv2.COLOR_RGB2GRAY).astype(np.float32)
        sc, sl, tt = self.locate(g)
        if sc < 0.6:
            return None, sc
        (s, (lx, ly)), (tbox, tm) = sl, tt
        warp = np.float32([[s, 0, lx], [0, s, ly]])
        try:
            _, warp = cv2.findTransformECC(tm, g, warp, cv2.MOTION_AFFINE,
                                           (cv2.TERM_CRITERIA_EPS | cv2.TERM_CRITERIA_COUNT, 60, 1e-5), None, 5)
        except cv2.error:
            pass
        x0, y0 = self.lbox[:2]
        A = warp[:, :2]; b = warp[:, 2] + A @ np.float32([x0 - tbox[0], y0 - tbox[1]])
        M = np.hstack([A, b[:, None]]).astype(np.float32)
        # a real match shows the old lines themselves where M puts them
        if not (0.85 < A[0, 0] < 1.15 and 0.85 < A[1, 1] < 1.15 and abs(A[0, 1]) < 0.05 and abs(A[1, 0]) < 0.05):
            return None, sc
        Tw = cv2.warpAffine(self.oldg, M, (W, H), flags=cv2.INTER_LINEAR)
        Sw = cv2.warpAffine(np.ones_like(self.oldg), M, (W, H)) > 0.99
        if Sw.sum() < 0.5 * self.oldg.size:
            return None, sc
        a, bb = Tw[Sw], g[Sw]
        a = a - a.mean(); bb = bb - bb.mean()
        if (a * bb).sum() / (np.sqrt((a * a).sum() * (bb * bb).sum()) + 1e-6) < 0.6:
            return None, sc
        return M, sc

    def runs(self, frame, M):
        """Where this screen shows: for each likely background level, the column runs where that plain background
        lies on three blank rows of the screen. [(level, [(c0, c1), ...]), ...], commonest level first."""
        l1t, l2b = self.info["lines"]
        lt = self.l1b_l2t
        ys = [int(round(M[1, 2] + M[1, 1] * r)) for r in (max(1, l1t - 4), (lt[0] + lt[1]) // 2, min(self.oldg.shape[0] - 2, l2b + 3))]
        px = frame[ys, 150:575].astype(np.float32)
        g = px.mean(2); sat = px.max(2) - px.min(2)
        cand = g[(sat < 25) & (g > 120)]
        if cand.size < 60:
            return []
        h, e = np.histogram(cand, bins=np.arange(120, 262, 6))
        out = []
        for i in np.argsort(-h)[:3]:
            if h[i] < max(30, 0.1 * h.max()):
                continue
            lv = e[i] + 3
            ok = ((np.abs(g - lv) < 14) & (sat < 25)).all(0)
            rr, start, gap, last = [], None, 0, None
            for j, v in enumerate(list(ok) + [False] * 3):
                if v:
                    if start is None:
                        start = j
                    last = j; gap = 0
                elif start is not None:
                    gap += 1
                    if gap > 2:
                        if last - start + 1 >= 25:
                            rr.append((150 + start, 150 + last + 1))
                        start = None
            if rr:
                out.append((lv, rr))
        return out

    def slide(self, frame, M0, dx_guess, span):
        """The screen moved sideways from M0 (partly hidden): (ncc, shift, motion blur, visible columns)."""
        Tw = cv2.warpAffine(self.oldg, M0, (W, H), flags=cv2.INTER_LINEAR)
        Sw = cv2.warpAffine(np.ones_like(self.oldg), M0, (W, H)) > 0.99
        rows = np.where(Sw.any(1))[0]
        ya, yb = rows[0] + 1, rows[-1]
        F = frame[ya:yb].astype(np.float32).mean(2)
        T, S = Tw[ya:yb], Sw[ya:yb]
        blurred = {k: (cv2.blur(T, (k, 1)) if k > 1 else T) for k in (1, 3, 5, 9, 15, 23)}
        overall = (-1, None, None, None)
        for _, rr in self.runs(frame, M0):
            for c0, c1 in rr:
                per_k = []
                for k, Tk in blurred.items():
                    best = (-1, None)
                    for dx in range(int(dx_guess - span), int(dx_guess + span) + 1):
                        if dx >= 0:
                            Ts, Ss = np.pad(Tk, ((0, 0), (dx, 0)))[:, :W], np.pad(S, ((0, 0), (dx, 0)))[:, :W]
                        else:
                            Ts, Ss = np.pad(Tk, ((0, 0), (0, -dx)))[:, -dx:], np.pad(S, ((0, 0), (0, -dx)))[:, -dx:]
                        Ts, Ss, Fv = Ts[:, c0:c1], Ss[:, c0:c1], F[:, c0:c1]
                        if (Ss.mean(0) > 0.8).sum() < 25:
                            continue
                        a, bb = Ts[Ss], Fv[Ss]
                        if a.std() < 8:
                            continue
                        a = a - a.mean(); bb = bb - bb.mean()
                        d = np.sqrt((a * a).sum() * (bb * bb).sum())
                        if d < 1e-3:
                            continue
                        ncc = float((a * bb).sum() / d)
                        if ncc > best[0]:
                            best = (ncc, dx)
                    per_k.append((best[0], best[1], k))
                top = max(p[0] for p in per_k)
                ncc, dx, k = next(p for p in per_k if p[0] >= top - 0.03)
                if ncc > overall[0]:
                    overall = (ncc, dx, k, (c0, c1))
        return overall

    def prepare(self, frames, windows):
        """frames(t0, t1) yields (n, frame); fills self.track[n] = (M, blur)."""
        log = []
        for t0, t1 in windows:
            seq = []
            for n, fr in frames(t0, t1):
                M, sc = self.whole(fr)
                if M is not None and sc < 0.85:
                    # whole, or partly covered by the next screen? A single run of plain background that does not
                    # reach both edges of the phone means covered: then follow it from its neighbours instead.
                    rr = self.runs(fr, M)
                    if rr and len(rr[0][1]) == 1 and (rr[0][1][0][0] > 200 or rr[0][1][0][1] < 515):
                        M = None
                seq.append([n, M, 1, sc, None if M is not None else fr, None])
            good = [i for i, q in enumerate(seq) if q[1] is not None]
            if not good:
                continue

            def follow(order):
                prev, vel = None, 0.0
                for i in order:
                    if seq[i][1] is not None and seq[i][4] is None:
                        if prev is not None and seq[prev][1] is not None:
                            vel = float(seq[i][1][0, 2] - seq[prev][1][0, 2])
                        prev = i
                        continue
                    if prev is None or seq[prev][1] is None:
                        continue
                    Mp = seq[prev][1]
                    ncc, dx, k, vis = self.slide(seq[i][4], Mp, vel, max(60, abs(vel) * 1.5 + 30))
                    if dx is None or ncc < 0.5:
                        seq[i][3] = ncc
                        prev = None
                        continue
                    M = Mp.copy(); M[0, 2] += dx
                    seq[i][1], seq[i][2], seq[i][3], seq[i][5] = M, k, round(-ncc, 3), vis  # negative score: followed
                    vel = float(dx)
                    prev = i
            follow(range(len(seq)))  # after the screen was whole: it slides away
            first = good[0]
            for i in range(first):
                seq[i][1] = None
            follow(range(min(first + 1, len(seq) - 1), -1, -1))  # before it was whole: it slid in
            for n, M, k, sc, _, vis in seq:
                if M is not None:
                    self.track[n] = (M, k, vis)
                log.append([n, round(float(sc), 3) if sc is not None else None, None if M is None else round(float(M[0, 2]), 1), k, vis])
        self.info["track"] = log

    # ---- pass 2: replace the words
    def apply(self, frame, n):
        if n not in self.track:
            return frame, 0
        M, k, vis = self.track[n]
        wp = lambda im: cv2.warpAffine(im, M, (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        w0 = lambda im: cv2.warpAffine(im, M, (W, H), flags=cv2.INTER_LINEAR, borderValue=0)
        new, old, bgw, mask = wp(self.new), wp(self.old), wp(self.bg), w0(self.mask)
        inside = w0(np.ones(self.mask.shape, np.float32))
        if k > 1:
            bl = lambda im: cv2.blur(im, (k, 1))
            new, old, bgw, mask, inside = bl(new), bl(old), bl(bgw), bl(mask), bl(inside)
        inside = inside > 0.99
        if vis is not None:
            cm = np.zeros(W, bool); cm[vis[0]:vis[1]] = True
            inside &= cm[None, :]
        f = frame.astype(np.float32)
        # the screen may be dimmed in a transition: fit frame = a * old + b for each colour on its own pixels
        sel = inside & ((f.max(2) - f.min(2)) < 40)
        if sel.sum() < 50:
            return frame, 0
        al, be = np.ones(3, np.float32), np.zeros(3, np.float32)
        use = sel.copy()
        for _ in range(3):
            for c in range(3):
                x, y = old[..., c][use], f[..., c][use]
                if x.std() > 6:
                    p = np.polyfit(x, y, 1)
                    al[c], be[c] = np.clip(p[0], 0.4, 1.6), p[1]
                else:
                    al[c], be[c] = np.clip(y.mean() / max(x.mean(), 1), 0.4, 1.6), 0
            r = np.linalg.norm(f - (old * al + be), axis=2)
            use = sel & (r < 30)
            if use.sum() < 50:
                return frame, 0
        og, ng = old * al + be, new * al + be
        # put the new words in, over the whole patch of the old ones (the screen is plain there)
        sat = f.max(2) - f.min(2)
        over = (mask > 0.3) & inside & (sat >= 40)  # something drawn over the screen: the callout's dot and glow
        m = cv2.GaussianBlur((mask * inside).astype(np.float32), (0, 0), 1.0)
        out = f * (1 - m[..., None]) + ng * m[..., None]
        if over.sum() > 20:
            # unmix it (frame = (1 - a) * screen + a * colour) and keep it on top of the new words
            C = np.median(f[over & (sat > np.percentile(sat[over], 70))], axis=0)
            ys, xs = np.where(cv2.dilate(over.astype(np.uint8), np.ones((9, 9), np.uint8)) > 0)
            o, fp, nn = og[ys, xs], f[ys, xs], ng[ys, xs]
            co = C - o
            a = np.clip(((fp - o) * co).sum(1) / np.maximum((co * co).sum(1), 1), 0, 1)
            fit = np.linalg.norm(fp - (o + a[:, None] * co), axis=1) < 40
            sel = (fit | (a > 0.85)) & (m[ys, xs] > 0.05)
            out[ys[sel], xs[sel]] = (1 - a[sel, None]) * nn[sel] + a[sel, None] * C
        return np.clip(out, 0, 255).astype(np.uint8), 1


# ---------------------------------------------------------------- the callout pill (intro)
class Callout:
    def __init__(self, ref, before, box, fdir, text_left, base, size):
        self.box = box
        x0, y0, x1, y1 = box
        self.ref = ref[y0:y1, x0:x1].astype(np.float32)
        self.bg0 = before[y0:y1, x0:x1].astype(np.float32)
        foot = np.linalg.norm(self.ref - self.bg0, axis=2)
        self.foot = np.clip(foot / 40.0, 0, 1)
        pill = np.array([38, 78, 88], np.float32)
        # new pill: the old one with its words painted out, then the new words
        r = ref.astype(np.float32).copy()
        tb = (text_left - 4, y0 + 10, x1 - 22, y1 - 7)
        n = np.linalg.norm(r[tb[1]:tb[3], tb[0]:tb[2]] - pill, axis=2)
        r[tb[1]:tb[3], tb[0]:tb[2]] = bgfit(r, tb, 3)
        f = font(fdir, "pj", size * 4, 600)
        span = text_width("133+ issues · and growing", f)  # the old words' width: the new ones fit inside it
        f = font(fdir, "pj", size * 4 * min(1.0, span / text_width("All the issues · and growing", f)), 600)
        yel, wht = (206, 222, 152), (232, 247, 249)
        w_all = text_width("All the ", f) / 4
        cov, colr = draw_runs([(text_left, base, "All the ", f, yel, 0), (text_left + w_all, base, "issues · and growing", f, wht, 0)])
        r = r + cov[..., None] * (colr - r)
        self.new = r[y0:y1, x0:x1]
        tb = (tb[0], tb[1], min(tb[2], int(text_left + span / 4 + 5)), tb[3])  # just the words, clear of the pill's end
        self.tb = tb
        self.cov = cov[y0:y1, x0:x1]
        self.colr = colr[y0:y1, x0:x1]
        # the old words' own pixels, inside the pill
        ref_f = ref.astype(np.float32)
        g = np.zeros((y1 - y0, x1 - x0), np.float32)
        seg = ref_f[tb[1]:tb[3], tb[0]:tb[2]]
        g[tb[1] - y0:tb[3] - y0, tb[0] - x0:tb[2] - x0] = (np.abs(seg - bgfit(ref_f, tb, 3)).max(-1) > 14)
        self.core = g
        self.glyph = cv2.dilate(g, np.ones((3, 3), np.uint8))
        # how bright the old words stand above their pill, as they stand
        filled = fill_mask(ref_f.copy(), tb, self.glyph[tb[1] - y0:tb[3] - y0, tb[0] - x0:tb[2] - x0] > 0)
        # how much of each pixel the old words cover (their ink is near white, the count's a pale yellow)
        self.ink = np.array(wht, np.float32)
        pb = filled[y0:y1, x0:x1]
        tp = self.ink - pb
        self.k = np.clip(((self.ref - pb) * tp).sum(-1) / np.maximum((tp * tp).sum(-1), 1), 0, 1) * self.glyph

    def apply(self, frame):
        x0, y0, x1, y1 = self.box
        o = frame[y0:y1, x0:x1].astype(np.float32)
        d = o - self.bg0
        errs = {}
        best = (1e18, 0, 0)
        for dx in range(0, 41):
            sref = blur_shift(self.ref - self.bg0, 0, dx, 0)
            sf = blur_shift(self.foot, 0, dx, 0)
            t = sref * sf[..., None]
            tt = float((t * t).sum())
            if tt < 1:
                continue
            al = max(0.0, min(1.0, float((t * d).sum()) / tt))
            e = float(((d - al * t) ** 2).sum())
            errs[dx] = e
            if e < best[0]:
                best = (e, al, dx)
        _, al, dx = best
        if al < 0.02:
            return frame, 0.0
        if dx - 1 in errs and dx + 1 in errs:  # between whole pixels
            e0, e1, e2 = errs[dx - 1], errs[dx], errs[dx + 1]
            den = e0 - 2 * e1 + e2
            if den > 0:
                dx = dx + max(-0.5, min(0.5, 0.5 * (e0 - e2) / den))
        # where the words are: match the old words themselves (bright on the pill), to a fraction of a pixel
        tb = self.tb
        gray = cv2.cvtColor(frame, cv2.COLOR_RGB2GRAY).astype(np.float32)
        tmpl = cv2.cvtColor(np.clip(self.ref, 0, 255).astype(np.uint8), cv2.COLOR_RGB2GRAY).astype(np.float32)
        tmpl = tmpl[tb[1] - y0:tb[3] - y0, tb[0] - x0:tb[2] - x0]
        sx0, sy0 = tb[0] - 6, tb[1] - 5
        area = gray[sy0:tb[3] + 5, sx0:min(W, tb[2] + 46)]
        r = cv2.matchTemplate(area, tmpl, cv2.TM_CCOEFF_NORMED)
        _, sc, _, (bx, by) = cv2.minMaxLoc(r)
        if sc < 0.5:  # sliding in or out, the words fade from the left: match their right part
            cut = int(tmpl.shape[1] * 0.45)
            r2 = cv2.matchTemplate(area, tmpl[:, cut:], cv2.TM_CCOEFF_NORMED)
            _, sc2, _, (bx2, by2) = cv2.minMaxLoc(r2)
            if sc2 > sc:
                r, sc, bx, by = None, sc2, bx2 - cut, by2
        dy = 0.0
        self.last_sc = sc
        if sc > 0.35:
            fx, fy = float(bx), float(by)
            if r is not None and 0 < bx < r.shape[1] - 1:
                a_, b_, c_ = r[by, bx - 1], r[by, bx], r[by, bx + 1]
                den = a_ - 2 * b_ + c_
                if den < 0:
                    fx += 0.5 * (a_ - c_) / den
            if r is not None and 0 < by < r.shape[0] - 1:
                a_, b_, c_ = r[by - 1, bx], r[by, bx], r[by + 1, bx]
                den = a_ - 2 * b_ + c_
                if den < 0:
                    fy += 0.5 * (a_ - c_) / den
            dx, dy = fx - 6, fy - 5
        frm = frame.astype(np.float32)
        # paint the old words out of the pill and lay the new ones at the old words' own strength
        out = frm.copy()
        ix = int(round(dx))
        box = (tb[0] + ix, tb[1], min(x1, tb[2] + ix), tb[3])
        sl = (slice(box[1] - y0, box[3] - y0), slice(box[0] - x0, box[2] - x0))
        m = blur_shift(self.glyph, 0, dx, dy)[sl] > 0.05
        m = cv2.dilate(m.astype(np.uint8), np.ones((3, 3), np.uint8))
        full = np.zeros((H, W), np.uint8)
        full[box[1]:box[3], box[0]:box[2]] = m
        out = cv2.inpaint(np.clip(out, 0, 255).astype(np.uint8), full, 3, cv2.INPAINT_TELEA).astype(np.float32)
        # the words fade in and out across their width, so their strength is measured column by column
        # (a word pixel is its own colour over whatever is behind it, at the word's strength there)
        k = blur_shift(self.k, 0, dx, dy)
        bgp = out[y0:y1, x0:x1]
        fb, cb = frm[y0:y1, x0:x1] - bgp, (self.ink - bgp) * k[..., None]
        num = cv2.GaussianBlur((fb * cb).sum(-1).sum(0)[None], (0, 0), 6)[0]
        den = cv2.GaussianBlur((cb * cb).sum(-1).sum(0)[None], (0, 0), 6)[0]
        ok = den > 0.05 * max(den.max(), 1e-6)
        if ok.sum() < 3:
            return frame, 0.0
        xs = np.arange(den.size)
        # the fade runs from the left: never stronger on the left than further right (weighted by how sure)
        v, wt = list(np.clip(num[ok] / den[ok], 0, 1)), list(den[ok])
        blocks = []
        for a_, w_ in zip(v, wt):
            blocks.append([a_, w_, 1])
            while len(blocks) > 1 and blocks[-2][0] > blocks[-1][0]:
                b2, b1 = blocks.pop(), blocks.pop()
                ww = b1[1] + b2[1]
                blocks.append([(b1[0] * b1[1] + b2[0] * b2[1]) / ww, ww, b1[2] + b2[2]])
        mono = np.array([b[0] for b in blocks for _ in range(b[2])])
        atx = np.clip(np.interp(xs, xs[ok], mono), 0, 1).astype(np.float32)
        at = float(atx[ok].mean())
        c = blur_shift(self.cov, 0, dx, dy) * atx[None, :]
        col = blur_shift(self.colr, 0, dx, dy)
        seg = out[y0:y1, x0:x1]
        out[y0:y1, x0:x1] = seg + c[..., None] * (col - seg)
        al = at
        return np.clip(out, 0, 255).astype(np.uint8), al


# ---------------------------------------------------------------- the caption of the intro's second line
class Caption:
    """'Every issue since 2013, and growing, / right in your pocket, even offline.' with the word that is being
    said in a yellow box, said words dark, the rest grey (as the video's own captions)."""

    def __init__(self, fdir, words, times, centre=360, base1=290.5, gap=35):
        self.f = font(fdir, "pj", 24 * 4, 500)
        self.words, self.times = words, times
        sp = 10.5
        lines = [words[:6], words[6:]]
        self.place = []
        for li, ws in enumerate(lines):
            boxes = [self.f.getbbox(w) for w in ws]
            ws_w = [(b[2] - b[0]) / 4 for b in boxes]
            total = sum(ws_w) + sp * (len(ws) - 1)
            x = centre - total / 2
            for w, b, ww in zip(ws, boxes, ws_w):
                self.place.append((w, x - b[0] / 4, base1 + li * gap, x, ww))
                x += ww + sp
        self.dark, self.grey, self.boxc, self.hit = (36, 55, 66), (173, 180, 172), (214, 218, 145), (30, 42, 40)
        self.ghost = 0.353

    def layer(self, t):
        """Coverage+colour of the caption at caption time t (seconds of the new voice)."""
        cur = max([i for i, s in enumerate(self.times) if s <= t], default=-1)
        runs, boxes = [], []
        for i, (w, x, by, inkx, ww) in enumerate(self.place):
            if i == cur:
                boxes.append((inkx - 6, by - 26, inkx + ww + 6, by + 7))
                runs.append((x, by, w, self.f, self.hit, 0))
            else:
                runs.append((x, by, w, self.f, self.dark if i < cur else self.grey, 0))
        cov, colr = draw_runs(runs)
        # words not yet said are the dark ink at about a third (grey on the light page, darker on the teal one)
        g = np.all(np.abs(colr - np.array(self.grey, np.float32)) < 1.5, -1)
        cov = np.where(g, cov * self.ghost, cov)
        colr = np.where(g[..., None], np.array(self.dark, np.float32), colr)
        if boxes:
            bx = Image.new("L", (W * 4, H * 4), 0)
            d = ImageDraw.Draw(bx)
            for b in boxes:
                d.rounded_rectangle([v * 4 for v in b], radius=7 * 4, fill=255)
            bm = np.asarray(bx.resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
            glow = cv2.GaussianBlur(bm, (0, 0), 3) * 0.25
            boxcov = np.clip(bm + glow * (1 - bm), 0, 1)
            # the yellow box under the words
            colr = np.where(cov[..., None] > 1e-4, colr, np.array(self.boxc, np.float32))
            under = np.array(self.boxc, np.float32)
            tot = np.clip(cov + boxcov * (1 - cov), 0, 1)
            mix = (cov[..., None] * colr + (boxcov * (1 - cov))[..., None] * under) / np.maximum(tot, 1e-4)[..., None]
            return tot, mix
        return cov, colr


# ---------------------------------------------------------------- the voice of the intro
def splice_intro_audio(wav_in, wav_out, s, e, fills, sr=48000):
    """Drop [s, e) ('over 133'), then give the same time back as quiet room tone in later pauses, so the sound keeps
    its length and the pictures their timing. fills: [(at, dur, src0, src1)], room tone looped from a quiet stretch
    src0..src1 (checked by ear-free level: no breath or word tail in it)."""
    a = np.fromfile(wav_in, dtype=np.float32).reshape(-1, 2)
    i = lambda t: int(round(t * sr))
    L = i(0.05)
    ramp = np.linspace(0, 1, L, dtype=np.float32)[:, None]

    def join(x, y):
        return np.concatenate([x[:-L], x[-L:] * (1 - ramp) + y[:L] * ramp, y[L:]])

    def tone(dur, src0, src1):
        src = a[i(src0):i(src1)]
        out = src
        while len(out) < i(dur) + L:
            out = join(out, src)
        return out[:i(dur) + L]
    part = join(a[:i(s)], a[i(e):i(fills[0][0])])
    for k, (at, dur, src0, src1) in enumerate(fills):
        nxt = fills[k + 1][0] if k + 1 < len(fills) else None
        part = join(part, tone(dur, src0, src1))
        part = join(part, a[i(at):i(nxt)] if nxt else a[i(at):])
    n = len(a)
    part = part[:n] if len(part) >= n else np.concatenate([part, a[len(part) - n:] * 0])
    part.astype(np.float32).tofile(wav_out)
    return dict(cut=round(e - s, 3), fills=[round(f[1], 3) for f in fills], samples=len(part), original=n)


def quiet_point(a, t0, t1, sr=48000):
    """The quietest 20 ms in [t0, t1] (centre), for clean joins in the voice."""
    seg = np.abs(a[int(t0 * sr):int(t1 * sr)]).mean(1)
    k = int(0.02 * sr)
    c = np.convolve(seg, np.ones(k) / k, mode="valid")
    return t0 + (int(np.argmin(c)) + k / 2) / sr


# ---------------------------------------------------------------- frames in and out
def frame_at(path, t):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ss", f"{t:.4f}", "-frames:v", "1", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.uint8).reshape(H, W, 3).copy()


def frames(path, t0, t1):
    """(n, frame) for every frame with t0 <= n/FPS <= t1."""
    dec = subprocess.Popen(["ffmpeg", "-v", "error", "-i", path, "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE)
    n = 0
    while True:
        raw = dec.stdout.read(W * H * 3)
        if len(raw) < W * H * 3 or n / FPS > t1:
            break
        if n / FPS >= t0:
            yield n, np.frombuffer(raw, np.uint8).reshape(H, W, 3).copy()
        n += 1
    dec.kill(); dec.wait()


def setup(name, src, fdir, tmp, voice=True):
    log = {}
    words_new = None
    if name == "guide-2-offline":
        ref = frame_at(src, 7.0)
        sub = Line(ref, (150, 174, 570, 226))
        big = (140, 160, 580, 256)  # room for the words' slide and blur when they are taken out
        cov_big = np.zeros((big[3] - big[1], big[2] - big[0]), np.float32)
        cov_big[174 - 160:226 - 160, 150 - 140:570 - 140] = sub.cov
        f = font(fdir, "pj", 22.25 * 4, 500)
        tr = 0.15 * 22.25 * 4
        text = "ALL THE ISSUES WORK OFFLINE"
        wid = text_width(text, f, tr) / 4
        capb = 185 - f.getbbox("A", anchor="ls")[1] / 4
        cov, colr = draw_runs([(360 - wid / 2 - f.getbbox("A", anchor="ls")[0] / 4, capb, text, f, (123, 131, 125), tr)])
        sav = SavedScreen(ref, (203, 550, 432, 603), fdir)
        sav.prepare(lambda a, b: frames(src, a, b), [(3.9, 11.6), (20.0, 26.6)])
        log["saved"] = sav.info

        # the subline fades in while the headline slides up through it, and fades out later: smooth tables
        sub.dys = range(-14, 26)
        fin = fade_table(sub, lambda a, b: frames(src, a, b), 5.36, 5.8, True)
        fout = fade_table(sub, lambda a, b: frames(src, a, b), 10.0, 10.34, False)
        rest_dy = fin[max(fin)][2]
        log["sub_in"] = {k: [None if x is None else round(x, 2) for x in v] for k, v in fin.items()}
        log["sub_out"] = {k: [None if x is None else round(x, 2) for x in v] for k, v in fout.items()}

        def patch(fr, t):
            info = {}
            n = round(t * FPS)
            if 5.1 <= t <= 10.5:
                tab = fin.get(n) or fout.get(n)
                if n < min(fin) or n > max(fout):
                    pass
                elif tab is not None:
                    al, sg, dy, _ = tab
                    info["sub"] = round(al, 2)
                    fr = np.clip(lay_local(fr, big, cov_big, cov, colr, al, sg, dy), 0, 255).astype(np.uint8)
                else:  # standing still between the fades
                    info["sub"] = 1.0
                    bg = bgfit(fr.astype(np.float32), sub.box, sub.ring)
                    fr = np.clip(lay(fr, sub.box, bg, cov, colr, 1.0, 0, rest_dy), 0, 255).astype(np.uint8)
            if 3.9 <= t <= 11.6 or 20.0 <= t <= 26.6:
                fr, sc = sav.apply(fr, round(t * FPS))
                info["saved"] = round(sc, 2)
            return fr, info
    else:
        ref = frame_at(src, 8.5)
        before = frame_at(src, 7.6)
        head = Line(ref, (340, 100, 522, 168), search_dx=40)
        hbox = (120, 96, 600, 172)
        fc = font(fdir, "cita", 67 * 4)
        gold, darkc = (175, 180, 93), (40, 74, 82)
        w1, w2 = text_width("All the ", fc) / 4, text_width("issues", fc) / 4
        x = 360 - (w1 + w2) / 2
        hb = 156.5  # baseline of the old "issues"
        hcov, hcol = draw_runs([(x, hb, "All the ", fc, gold, 0), (x + w1, hb, "issues", fc, darkc, 0)])
        call = Callout(ref, before, (404, 380, 716, 428), fdir, 432, 412, 20.25)
        sav_ref = frame_at(src, 11.67)
        sav = SavedScreen(sav_ref, (203, 550, 432, 603), fdir)
        sav.prepare(lambda a, b: frames(src, a, b), [(9.8, 14.8)])
        log["saved"] = sav.info
        cap_box = (40, 258, 680, 343)
        # voice: find the joins, splice, and time the caption on the new voice
        if voice:
            wav = os.path.join(tmp, "a.f32")
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", src, "-ac", "2", "-ar", "48000", "-f", "f32le", wav], check=True)
            a = np.fromfile(wav, dtype=np.float32).reshape(-1, 2)
            # "2013," ends 7.02; "over" 7.70-8.09, "one hundred" 8.17-8.62, "thirty-three" 8.68-9.26 (with a dip
            # at 8.64 inside it); "and growing" starts 9.45. Cut from the quiet before "over" to the quiet before "and".
            s = quiet_point(a, 7.50, 7.68)
            e = quiet_point(a, 9.30, 9.43)
            p1 = quiet_point(a, 10.0, 10.4)    # growing | right
            pm = quiet_point(a, 11.45, 12.0)   # pocket | even
            p2 = quiet_point(a, 12.85, 13.6)   # offline (its "-line" ends 12.70) | Press
        else:
            s, e, p1, pm, p2 = 7.60, 9.36, 10.2, 11.7, 13.2
        cut = e - s
        f1 = 0.55
        fm = 0.55
        f2 = cut - f1 - fm
        if voice:
            fills = [(p1, f1, 10.03, 10.43), (pm, fm, 11.45, 11.95), (p2, f2, 12.82, 13.22)]
            log["voice"] = dict(s=s, e=e, p1=p1, pm=pm, p2=p2, **splice_intro_audio(wav, os.path.join(tmp, "b.f32"), s, e, fills))
        else:
            log["voice"] = dict(f1=f1, fm=fm, f2=f2)
        old = [("Every", 5.32), ("issue", 5.62), ("since", 5.94), ("2013,", 6.26), ("and", 9.46), ("growing,", 9.62),
               ("right", 10.46), ("in", 10.74), ("your", 10.92), ("pocket,", 11.04), ("even", 12.06), ("offline.", 12.30)]
        words = [w for w, _ in old]

        def newt(t0):
            if t0 < s: return t0
            if t0 < p1: return t0 - cut
            if t0 < pm: return t0 - cut + f1
            if t0 < p2: return t0 - cut + f1 + fm
            return t0
        times = [newt(t0) - 0.04 for _, t0 in old]
        log["caption_times"] = [round(x, 2) for x in times]
        cap = Caption(fdir, words, times)

        # the headline: the old count and word fade in blurred from below, stand still, then rise and fade away;
        # tables smoothed from fits of the old word "issues" (alpha 1 = as it stands), frame number -> (alpha, blur, dy)
        h_in = {153: (0.05, 7, 12), 154: (0.09, 6, 12), 155: (0.15, 5, 12), 156: (0.23, 4, 12), 157: (0.32, 3.5, 11),
                158: (0.45, 3, 11), 159: (0.58, 2.2, 10), 160: (0.66, 1.6, 9), 161: (0.72, 0.8, 8), 162: (0.83, 0.8, 6),
                163: (0.89, 0.8, 5), 164: (0.96, 0.5, 3), 165: (0.98, 0, 2), 166: (1.0, 0, 1), 167: (1.0, 0, 1),
                168: (1.0, 0, 1), 169: (1.0, 0, 0)}
        h_out = {283: (1.0, 0, -1), 284: (0.95, 0, -3), 285: (0.80, 0.8, -4), 286: (0.67, 0.8, -7), 287: (0.62, 1.6, -9),
                 288: (0.45, 1.6, -13), 289: (0.37, 3.5, -15), 290: (0.19, 3.5, -19), 291: (0.07, 7, -21), 292: (0.02, 7, -23)}
        rbox = (100, 74, 620, 178)  # where the old headline can be, with its slide and blur
        # the old glyphs as they stand (every count from 129 to 133+), to take out wherever the threshold misses
        stand = np.zeros((H, W), bool)
        for n0, fr0 in frames(src, 5.6, 9.4):
            if n0 % 6:
                continue
            a0 = fr0.astype(np.float32)
            d0 = np.abs(a0[hbox[1]:hbox[3], hbox[0]:hbox[2]] - bgfit(a0, hbox, 8)).max(-1)
            stand[hbox[1]:hbox[3], hbox[0]:hbox[2]] |= d0 > 14
        stand = cv2.dilate(stand.astype(np.uint8), np.ones((5, 5), np.uint8)).astype(np.float32)
        log["head_in"] = h_in; log["head_out"] = h_out

        def take_head(fr, n, sigma, dy):
            """Fill the old headline's pixels with a smooth fit of the background right around them."""
            a = fr.astype(np.float32)
            box = head_box(n, dy)
            x0, y0, x1, y1 = box
            seg = a[y0:y1, x0:x1]
            sm = blur_shift(stand[y0:y1, x0:x1], sigma, 0, dy) > 0.03
            if n < 170:  # while it counts up, the shorter count moves the word left
                sm = np.maximum.reduce([np.roll(sm, -d, 1) for d in range(0, 44, 4)])
            m = np.maximum(sm, np.abs(seg - bgfit(a, box, 8)).max(-1) > 14).astype(np.uint8)
            k = 5 + 2 * int(round(sigma * 1.5))
            m = cv2.dilate(m, np.ones((k, k), np.uint8)) > 0
            fill_mask(a, box, m)
            return a

        def head_box(n, dy):
            """Low enough for the word as it rises from below; above "EVERY ISSUE SINCE 2013" once that is there."""
            x0, y0, x1, y1 = rbox
            return (x0, y0, x1, 194 if n < 161 else 178 + min(0, dy))

        def put_head(a, n, alpha, sigma, dy):
            x0, y0, x1, y1 = head_box(n, dy)
            c = blur_shift(hcov[y0:y1, x0:x1], sigma, 0, dy) * min(alpha, 1.0)
            cc = blur_shift(hcol[y0:y1, x0:x1], sigma * 0.5, 0, dy)
            seg = a[y0:y1, x0:x1]
            a[y0:y1, x0:x1] = seg + c[..., None] * (cc - seg)
            return np.clip(a, 0, 255).astype(np.uint8)

        # the caption fades in while the logo rises out of its way, stands, then crossfades into the next one;
        # its old words are taken out where they stand (the logo passing above them is kept)
        cx0, cy0, cx1, cy1 = cap_box
        cmask = np.zeros((cy1 - cy0, cx1 - cx0), bool)
        for n0, fr0 in frames(src, 5.5, 13.07):
            if n0 % 6:
                continue
            a0 = fr0.astype(np.float32)
            cmask |= np.abs(a0[cy0:cy1, cx0:cx1] - bgfit(a0, cap_box, 6)).max(-1) > 12
        cmask = cv2.dilate(cmask.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0
        # (opacity, blur) as it comes in; opacity measured on the teal page with the ink at a third
        c_in = {142: (0.25, 3), 143: (0.30, 2.5), 144: (0.45, 2), 145: (0.55, 1.6), 146: (0.60, 1.2), 147: (0.65, 0.8),
                148: (0.70, 0.5), 149: (0.75, 0), 150: (0.78, 0), 151: (0.80, 0), 152: (0.83, 0), 153: (0.85, 0),
                154: (0.87, 0), 155: (0.90, 0), 156: (0.92, 0), 157: (0.94, 0), 158: (0.95, 0), 159: (0.96, 0),
                160: (0.98, 0)}
        # how much of the old caption is left as "Press play and listen..." crossfades in (fitted on the frames)
        c_out = {396: 0.976, 397: 0.943, 398: 0.903, 399: 0.867, 400: 0.769, 401: 0.682, 402: 0.535, 403: 0.394,
                 404: 0.25, 405: 0.112}

        def cap_frame(fr, t, al, sg):
            a = fill_mask(fr.astype(np.float32), cap_box, cmask)
            cc, ccol = cap.layer(t)
            seg = a[cy0:cy1, cx0:cx1]
            c = blur_shift(cc[cy0:cy1, cx0:cx1], sg, 0, 0) * min(al, 1.0)
            col = blur_shift(ccol[cy0:cy1, cx0:cx1], sg * 0.5, 0, 0)
            a[cy0:cy1, cx0:cx1] = seg + c[..., None] * (col - seg)
            return np.clip(a, 0, 255).astype(np.uint8)

        n_last, last = next(iter((n0, f0) for n0, f0 in frames(src, 13.06, 13.08)))
        cdelta = cap_frame(last, n_last / FPS, 1.0, 0)[cy0:cy1, cx0:cx1].astype(np.float32) - last[cy0:cy1, cx0:cx1]
        log["caption_last_frame"] = n_last

        def patch(fr, t):
            info = {}
            n = round(t * FPS)
            if min(h_in) <= n <= max(h_out):
                al, sg, dy = h_in.get(n) or h_out.get(n) or (1.0, 0, 0)
                if n in h_out:
                    al = min(1.0, al)
                info["head"] = al
                fr = put_head(take_head(fr, n, sg, dy), n, al, sg, dy)
            if 7.5 <= t <= 10.0:
                fr, al = call.apply(fr)
                info["call"] = round(al, 2)
            if min(c_in) <= n <= n_last:
                al, sg = c_in.get(n, (1.0, 0))
                info["cap"] = al
                fr = cap_frame(fr, t, al, sg)
            elif n_last < n <= max(c_out):
                al = c_out.get(n, 1.0)
                info["cap"] = al
                a = fr.astype(np.float32)
                a[cy0:cy1, cx0:cx1] += al * cdelta
                fr = np.clip(a, 0, 255).astype(np.uint8)
            if 9.8 <= t <= 14.8:
                fr, sc = sav.apply(fr, round(t * FPS))
                info["saved"] = round(sc, 2)
            return fr, info
        words_new = True
    return patch, log, words_new


def run(name, src, dst, fdir, review=None):
    tmp = dst + ".work"
    os.makedirs(tmp, exist_ok=True)
    patch, log, words_new = setup(name, src, fdir, tmp)
    # stream every frame through
    dec = subprocess.Popen(["ffmpeg", "-v", "error", "-i", src, "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE)
    vid = os.path.join(tmp, "v.mp4")
    enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                            "-c:v", "libx264", "-preset", "slow", "-crf", "19", "-pix_fmt", "yuv420p", "-movflags", "+faststart", vid], stdin=subprocess.PIPE)
    n, per = 0, []
    while True:
        raw = dec.stdout.read(W * H * 3)
        if len(raw) < W * H * 3:
            break
        fr = np.frombuffer(raw, np.uint8).reshape(H, W, 3).copy()
        t = n / FPS
        fr, info = patch(fr, t)
        if info:
            per.append(dict(t=round(t, 3), **info))
        if review and info and n % 3 == 0:
            Image.fromarray(fr).save(os.path.join(review, f"{name}-{n:04d}.jpg"), quality=88)
        enc.stdin.write(fr.tobytes())
        n += 1
    enc.stdin.close(); enc.wait(); dec.wait()
    log["frames"] = n
    log["per_frame"] = per
    if words_new:
        aud = ["-f", "f32le", "-ar", "48000", "-ac", "2", "-i", os.path.join(tmp, "b.f32")]
    else:
        aud = ["-i", src]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", vid] + aud + ["-map", "0:v", "-map", "1:a", "-c:v", "copy", "-c:a", "aac", "-b:a", "128k",
                    "-movflags", "+faststart", "-shortest", dst], check=True)
    return log


if __name__ == "__main__":
    name, src, dst, fdir = sys.argv[1:5]
    review = sys.argv[5] if len(sys.argv) > 5 else None
    if review:
        os.makedirs(review, exist_ok=True)
    log = run(name, src, dst, fdir, review)
    json.dump(log, open((review or ".") + f"/{name}-log.json", "w"), indent=1)
    print(name, {k: v for k, v in log.items() if k != "per_frame"})
