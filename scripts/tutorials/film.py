"""Film one website tutorial video on the live site (Playwright, Chromium, 1440x900 at 2x).

  python3 film.py <n> <voice dir> <out dir>

Writes <out>/frames/*.jpg (real screenshots of the site) and <out>/timeline.json, which says when each
screenshot is shown and where the camera, the cursor and the click rings go. render.py turns that into video.
Nothing is sent from the site: the contact form's server call is answered inside this browser.
"""
import asyncio, json, math, os, re, sys, time, wave
from playwright.async_api import async_playwright
import plan

SITE = os.environ.get("SITE", "https://soi-preview.pages.dev")
VW, VH, DSF, FPS = 1440, 900, 2, 30

BLUR_JS = r"""() => { const re = /whatsapp|chatgpt|claude|gemini|perplexity|grok|facebook|youtube|instagram|twitter|linkedin|telegram|google play|app store|^x$/i, out = [];
  document.querySelectorAll('a, button, .soi-store').forEach(e => {
    const lab = ((e.getAttribute('aria-label') || '') + ' ' + (e.title || '') + ' ' + (e.innerText || '')).trim();
    if (!lab || lab.length > 60 || !(re.test(lab) || re.test((e.getAttribute('aria-label') || '').trim()))) return;
    const ic = e.querySelectorAll('svg, img'); (ic.length ? [...ic] : [e]).forEach(i => { const r = i.getBoundingClientRect();
      if (r.width > 0 && r.bottom > 0 && r.top < innerHeight) out.push([r.x, r.y, r.width, r.height]); }); });
  return out; }"""

FIND_JS = r"""([kind, pat]) => {
  const vis = e => { const r = e.getBoundingClientRect(), s = getComputedStyle(e); return r.width > 2 && r.height > 2 && r.right > 0 && r.left < innerWidth && s.visibility !== 'hidden' && s.opacity !== '0'; };
  const onscreen = e => { const r = e.getBoundingClientRect(); return r.bottom > 0 && r.top < innerHeight ? 0 : 1; };
  let rx = null; if (kind === 'text') { const m = pat.match(/^\/(.*)\/([a-z]*)$/); rx = m ? new RegExp(m[1], m[2]) : new RegExp(pat.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'i'); }
  const want = e => { const lab = (e.getAttribute('aria-label') || '').trim(), t = (e.innerText || '').trim();
    if (kind === 'vis') { const p = pat.toLowerCase(), first = t.split('\n')[0].trim().toLowerCase(); return (first.startsWith(p) && first.length <= p.length + 3) || lab.toLowerCase().includes(p); }
    return rx.test(t) && t.length < 400; };
  let c = [...document.querySelectorAll(kind === 'vis' ? 'button, a, [role], label, input, li, span' : 'body *')].filter(e => vis(e) && want(e));
  if (!c.length) return null;
  c.sort((a, b) => { const A = a.getBoundingClientRect(), B = b.getBoundingClientRect(); return (onscreen(a) - onscreen(b)) || (A.width * A.height - B.width * B.height); });
  let e = c[0];
  return [e.getBoundingClientRect().x, e.getBoundingClientRect().y, e.getBoundingClientRect().width, e.getBoundingClientRect().height]; }"""

POPUP_JS = r"""(pat) => { const vis = e => { const r = e.getBoundingClientRect(); return r.width > 2 && r.height > 2; };
  const p = pat.toLowerCase(); let e = [...document.querySelectorAll('body *')].filter(x => vis(x) && (x.innerText || '').trim().toLowerCase().startsWith(p))
    .sort((a, b) => a.innerText.length - b.innerText.length)[0];
  if (!e) return null;
  for (let x = e; x && x !== document.body; x = x.parentElement) { const s = getComputedStyle(x), role = x.getAttribute('role') || '';
    if (s.position === 'absolute' || s.position === 'fixed' || /menu|dialog|listbox/.test(role)) { const r = x.getBoundingClientRect(); return [r.x, r.y, r.width, r.height]; } }
  const r = e.parentElement.getBoundingClientRect(); return [r.x, r.y, r.width, r.height]; }"""

DUMP_JS = r"""() => [...document.querySelectorAll('button, a, input, textarea, select, [role=button], [role=tab], [role=option], li[data-v]')]
  .filter(e => { const r = e.getBoundingClientRect(); return r.width > 2 && r.height > 2 && r.bottom > 0 && r.top < innerHeight; })
  .slice(0, 70).map(e => { const r = e.getBoundingClientRect(); return `${e.tagName.toLowerCase()}${e.className && typeof e.className === 'string' ? '.' + e.className.trim().split(/\s+/).slice(0, 2).join('.') : ''}`
    + `${e.getAttribute('aria-label') ? '[' + e.getAttribute('aria-label') + ']' : ''}"${(e.innerText || e.value || '').trim().replace(/\s+/g, ' ').slice(0, 28)}"@${Math.round(r.x)},${Math.round(r.y)}`; })"""

def ease(x): return x * x * (3 - 2 * x)

def wav_len(p):
    with wave.open(p) as w: return w.getnframes() / w.getframerate()

class Film:
    def __init__(self, page, out):
        self.page, self.out, self.t = page, out, 0.0
        self.frames, self.cams, self.curs, self.clicks, self.spots, self.vis, self.log = [], [], [], [], [], [], []
        self.cx, self.cy, self.n, self.dumps = VW / 2 + 160, VH / 2 + 120, 0, 0
        os.makedirs(out + "/frames", exist_ok=True)

    def note(self, s):
        print(f"  [{self.t:6.2f}] {s}"); self.log.append(f"{self.t:.2f} {s}")
        if s.startswith("!!") and self.dumps < 4:
            self.dumps += 1; asyncio.ensure_future(self.dump())

    async def dump(self):
        """What can be pressed on the page right now, to fix a shot plan that missed."""
        try:
            items = await self.page.evaluate(DUMP_JS)
            line = f"   page {self.page.url} scrollY={await self.page.evaluate('scrollY')}: " + " | ".join(items)
            print(line[:4000]); self.log.append(line[:4000])
        except Exception as e: print("   dump failed", e)

    async def shot(self, kind="fade", at=None):
        self.n += 1; f = f"frames/{self.n:05d}.jpg"
        await self.page.screenshot(path=f"{self.out}/{f}", type="jpeg", quality=90)
        try: blur = await self.page.evaluate(BLUR_JS)
        except Exception: blur = []
        self.frames.append(dict(t=round(self.t if at is None else at, 3), f=f, kind=kind, blur=blur))

    def loc(self, sel):
        if isinstance(sel, tuple): return self.page.locator(sel[0] + " >> visible=true").nth(sel[1])
        return self.page.locator(sel + " >> visible=true").first

    async def rect(self, target):
        if target is None: return None
        if isinstance(target, tuple) and len(target) == 4 and all(isinstance(v, (int, float)) for v in target): return list(target)
        sels = target if isinstance(target, list) else [target]
        box = None
        for s in sels:
            b = await self._bbox(s)
            if not b: continue
            r = [b["x"], b["y"], b["x"] + b["width"], b["y"] + b["height"]]
            box = r if box is None else [min(box[0], r[0]), min(box[1], r[1]), max(box[2], r[2]), max(box[3], r[3])]
        return None if box is None else [box[0], box[1], box[2] - box[0], box[3] - box[1]]

    async def _bbox(self, s):
        l = self.loc(s)
        try:
            await l.wait_for(state="visible", timeout=4000)
            return await l.bounding_box()
        except Exception as e:
            self.note(f"!! not found: {s} ({str(e)[:80]})"); return None

    async def scroll_to(self, y1, dur):
        p = self.page; y0 = await p.evaluate("scrollY")
        y1 = max(0, min(y1, await p.evaluate("document.documentElement.scrollHeight - innerHeight")))
        if abs(y1 - y0) < 2: return
        n = max(1, round(dur * FPS)); t0 = self.t
        for i in range(1, n + 1):
            await p.evaluate(f"scrollTo(0, {y0 + (y1 - y0) * ease(i / n):.1f})")
            await self.shot("hard", at=t0 + i / FPS)
        await p.wait_for_timeout(300); await self.shot("hard", at=t0 + dur + 0.02)
        self.t = t0 + dur

    async def in_view(self, get):
        """get() returns a rect in the viewport; scroll it into view (filmed) when it is off screen."""
        r = await get()
        if r and (r[1] < 70 or r[1] + r[3] > VH - 50):
            y0 = await self.page.evaluate("scrollY")
            await self.scroll_to(y0 + r[1] - VH * 0.42, 0.7)
            r = await get()
        return r

    def cam(self, z, r, dur, zmax=1.9):
        if r is None: cx, cy, z = VW / 2, VH / 2, (z or 1.0)
        else:
            x, y, w, h = r; cx, cy = x + w / 2, y + h / 2
            if z is None: z = max(1.0, min(zmax, 0.80 * VW / max(w, 1), 0.62 * VH / max(h, 1)))
        self.cams.append(dict(t=round(self.t, 3), dur=dur, z=round(z, 3), cx=round(cx, 1), cy=round(cy, 1)))

    async def glide(self, r, dur):
        x, y = r[0] + r[2] / 2, r[1] + r[3] / 2
        self.curs.append(dict(t=round(self.t, 3), dur=dur, x0=self.cx, y0=self.cy, x1=x, y1=y))
        self.cx, self.cy = x, y; self.t += dur

    async def do(self, a):
        p, k = self.page, a[0]
        if k == "goto":
            first = not self.frames
            await p.goto(SITE + a[1], wait_until="load", timeout=60000)
            try: await p.wait_for_load_state("networkidle", timeout=6000)
            except Exception: pass
            await p.add_style_tag(content="html{scroll-behavior:auto!important} *{caret-color:transparent}")
            await p.wait_for_timeout(int(1200 + 1000 * a[2]))
            await self.shot("first" if first else "fade")
        elif k == "cam":
            z, target, dur = a[1], a[2], a[3]
            self.cam(z, await self.rect(target), dur, a[4] if len(a) > 4 else 1.9)
        elif k == "camvis":
            r = await p.evaluate(POPUP_JS, a[2]); self.cam(None, r, a[1]) if r else self.note(f"!! camvis {a[2]}")
        elif k == "camtext":
            r = await p.evaluate(FIND_JS, ["text", a[1]]); self.cam(None, r, a[2]) if r else self.note(f"!! camtext {a[1]}")
        elif k in ("move", "movevis", "movetext"):
            r = await self.in_view(lambda: self.rect(a[1]) if k == "move" else p.evaluate(FIND_JS, ["vis" if k == "movevis" else "text", a[1]]))
            if r: await self.glide(r, a[2])
            else: self.note(f"!! {k} {a[1]}"); self.t += a[2]
        elif k in ("click", "clickvis", "hover"):
            r = await self.in_view(lambda: self.rect(a[1]) if k != "clickvis" else p.evaluate(FIND_JS, ["vis", a[1]]))
            if not r: self.note(f"!! {k} {a[1]}"); self.t += a[2] + a[3]; return
            await self.glide(r, a[2])
            x, y = r[0] + r[2] / 2, r[1] + r[3] / 2
            if k == "hover": await p.mouse.move(x, y, steps=4)
            else:
                self.clicks.append(dict(t=round(self.t, 3), x=x, y=y))
                await p.mouse.move(x, y, steps=2); await p.mouse.click(x, y)
            await p.wait_for_timeout(int(250 + 1000 * a[3]))
            await self.shot("fade", at=self.t + 0.1); self.t += 0.1 + a[3]
        elif k == "type":
            r = await self.in_view(lambda: self.rect(a[1]))
            if not r: self.note(f"!! type {a[1]}"); return
            await self.glide(r, 0.5); x, y = r[0] + r[2] / 2, r[1] + r[3] / 2
            self.clicks.append(dict(t=round(self.t, 3), x=x, y=y)); await p.mouse.click(x, y); await p.wait_for_timeout(200)
            await self.shot("fade"); self.t += 0.25
            for ch in a[2]:
                await p.keyboard.type(ch); await self.shot("hard"); self.t += 1 / a[3]
        elif k == "press":
            await p.keyboard.press(a[1]); await p.wait_for_timeout(500); await self.shot("fade", at=self.t + 0.05); self.t += 0.3
        elif k == "scroll":
            tgt, dur = a[1], a[2]; off = a[3] if len(a) > 3 else 100
            y0 = await p.evaluate("scrollY")
            if tgt == "bottom": y1 = await p.evaluate("document.documentElement.scrollHeight - innerHeight")
            elif isinstance(tgt, str) and tgt.startswith("+"): y1 = y0 + int(tgt[1:])
            else:
                r = await self.rect(tgt)
                if not r: self.t += dur; return
                y1 = y0 + r[1] - off
            y1 = max(0, min(y1, await p.evaluate("document.documentElement.scrollHeight - innerHeight")))
            n = max(1, round(dur * FPS)); t0 = self.t
            for i in range(1, n + 1):
                await p.evaluate(f"scrollTo(0, {y0 + (y1 - y0) * ease(i / n):.1f})")
                await self.shot("hard", at=t0 + i / FPS)
            await p.wait_for_timeout(400); await self.shot("hard", at=t0 + dur + 0.02)
            self.t = t0 + dur
        elif k == "live":
            secs, fps = a[1], a[2]; t0, s0 = self.t, time.monotonic()
            while (el := time.monotonic() - s0) < secs:
                await self.shot("hard", at=t0 + el)
                rest = 1 / fps - (time.monotonic() - s0 - el)
                if rest > 0: await asyncio.sleep(rest)
            self.t = t0 + secs
        elif k == "spot":
            self.spots.append(dict(t=round(self.t, 3), dur=a[2], r=await self.rect(a[1]) if a[1] else None))
        elif k == "cursor":
            self.vis.append(dict(t=round(self.t, 3), on=a[1]))
        elif k == "wait":
            self.t += a[1]
        elif k == "js":
            try:
                res = await p.evaluate(plan.JS.get(a[1], a[1]))
                if res: self.note(f"js: {str(res)[:1500]}")
            except Exception as e: self.note(f"!! js {str(e)[:120]}")
        elif k == "clickright":   # click the right answer on camera
            i = await p.evaluate(plan.JS["QUIZ_RIGHT"])
            if i < 0: self.note("!! right answer not found, using the first"); i = 0
            await self.do(("click", f".z-opt >> nth={i}", a[1], a[2]))
        elif k == "quizdone":   # answer the rest off camera with real clicks, until the scoreboard shows
            log = []
            for _ in range(40):
                if await p.locator(".z-res-title >> visible=true").count(): break
                nx = p.locator(".z-next:not([hidden]) >> visible=true")
                if await nx.count() and await nx.first.is_enabled():
                    await nx.first.click(force=True); await p.wait_for_timeout(700)
                    log.append(await p.evaluate("(document.querySelector('.z-count')||{}).textContent||'?'")); continue
                op = p.locator(".z-opt:not([disabled]) >> visible=true")
                if await op.count():
                    i = await p.evaluate(plan.JS["QUIZ_RIGHT"])
                    log.append(f"right={i}")
                    if i < 0: log.append(str(await p.evaluate("(document.querySelector('.z-question')||{}).textContent")) [:50])
                    if i < 0 or len(log) in (6, 14): i = 1 if i == 0 else 0   # a realistic score: two wrong answers
                    await p.locator(".z-opt").nth(i).click(force=True); await p.wait_for_timeout(600); continue
                await p.wait_for_timeout(400)
            ok = await p.locator(".z-res-title >> visible=true").count()
            if ok: await p.locator(".z-res-title").first.scroll_into_view_if_needed(); await p.wait_for_timeout(600)
            self.note(("" if ok else "!! ") + "quiz: " + " ".join(log))
        elif k == "shot":
            await self.shot(a[1] if len(a) > 1 else "fade")
        else:
            self.note(f"!! unknown action {k}")

async def setup_progress(page):
    """Play the first article of the latest issue for a few seconds, so Continue reading has something to show."""
    await page.goto(SITE + "/issues/2026-11/", wait_until="load", timeout=60000)
    await page.wait_for_timeout(1500)
    await page.locator(".ev-item button.ev-tab").first.click(); await page.wait_for_timeout(1200)
    await page.locator(".ev-item.is-open .ev-pl-play").first.click(); await page.wait_for_timeout(9500)
    await page.locator(".ev-item.is-open .ev-pl-play").first.click(); await page.wait_for_timeout(1200)

async def main(n, vo, out):
    v = plan.VIDEOS[n - 1]
    starts, t = [], plan.VO_START - plan.BODY_START
    for stem, cap, acts in v["lines"]:
        d = wav_len(os.path.join(vo, stem + ".wav")); starts.append((t, d)); t += d + plan.GAP
    body_end = t - plan.GAP + plan.TAIL
    async with async_playwright() as pw:
        b = await pw.chromium.launch(args=["--autoplay-policy=no-user-gesture-required", "--hide-scrollbars"])
        ctx = await b.new_context(viewport={"width": VW, "height": VH}, device_scale_factor=DSF, locale="en-GB")
        await ctx.add_init_script("try{localStorage.setItem('soi-invite-closed', String(Date.now()))}catch(e){}")
        await ctx.route("**/api/contact", lambda r: r.fulfill(status=200, content_type="application/json", body='{"ok":true,"token":"film"}'))
        page = await ctx.new_page()
        if v.get("setup") == "progress": await setup_progress(page)
        f = Film(page, out)
        for i, (stem, cap, acts) in enumerate(v["lines"]):
            st = starts[i][0]
            if f.t > st + 0.35: f.note(f"!! line {i+1} starts {f.t - st:.2f}s late")
            f.t = max(f.t, st)
            f.note(f"line {i+1}: {cap[:60]}")
            for a in acts:
                try: await f.do(a)
                except Exception as e: f.note(f"!! {a[0]} failed: {str(e)[:160]}")
        await asyncio.sleep(1.5)   # let the page notes for any miss finish
        if f.t > body_end: f.note(f"!! actions run {f.t - body_end:.2f}s past the voice"); body_end = f.t + 0.3
        await b.close()
    json.dump(dict(n=n, name=v["name"], title=v["title"], vw=VW, vh=VH, dsf=DSF, body_end=round(body_end, 3),
                   lines=[dict(stem=s, cap=c, t=round(st, 3), d=round(d, 3)) for (s, c, _), (st, d) in zip(v["lines"], starts)],
                   frames=f.frames, cams=f.cams, curs=f.curs, clicks=f.clicks, spots=f.spots, vis=f.vis, log=f.log),
              open(out + "/timeline.json", "w"), indent=0)
    print(f"{v['name']}: {len(f.frames)} frames, body {body_end:.1f}s, problems: {sum('!!' in l for l in f.log)}")

if __name__ == "__main__":
    asyncio.run(main(int(sys.argv[1]), sys.argv[2], sys.argv[3]))
