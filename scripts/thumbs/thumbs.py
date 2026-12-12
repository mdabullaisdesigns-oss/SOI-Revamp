"""Designed thumbnails for the 8 website tutorial videos (the "New here? Start with these" row).

  python3 scripts/thumbs/thumbs.py [n ...]

For each video it opens the live preview site in Chromium (1440x900 at 2x), sets up the screen that
video teaches, takes a crisp crop of it, and lays that crop out with the topic and its number in the
brand colours and fonts. Writes site/photos/video/web-N-name.webp (1280x720). The same file is the
card image and the player's poster. Nothing is sent from the site: the contact form is only filled in.
"""
import asyncio, html, json, os, sys
from playwright.async_api import async_playwright
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SITE = os.environ.get("SITE", "https://soi-preview.pages.dev")
OUT = os.path.join(ROOT, "site", "photos", "video")
TMP = os.environ.get("THUMB_TMP", "/tmp/soi-thumbs")
VW, VH, DSF = 1440, 900, 2
ART = ".ev-item.is-open"

# Window on the thumbnail that holds the crop (design px on a 1280x720 canvas)
WX, WY, WW, WH, BAR = 600, 92, 580, 536, 34
ASPECT = WW / (WH - BAR)

SCENES = [
 dict(n=1, name="web-1-tour", word="Quick tour",
      steps=[("goto", "/?tour=1", 2.6)], clip=[".soi-tour-card"], pad=70, focus=".soi-tour-next"),
 dict(n=2, name="web-2-read-along", word="Read-along",
      steps=[("goto", "/issues/2026-11/", 1.5), ("click", ".ev-item button.ev-tab", 1.4), ("scroll", ART + " .ev-pl-play", 200),
             ("click", ART + " .ev-pl-play", 6.0), ("scroll", ART + " .ev-pl-play", 200)],
      clip=[ART + " .ev-pl-play", ("line", ART + " .ev-s", 1)], pad=28, mw=560, anchor="left", focus=("line", ART + " .ev-s.is-reading", 0), fw=440),
 dict(n=3, name="web-3-archive", word="The Archive",
      steps=[("goto", "/archive/", 1.8), ("scroll", "#y2025", 150)],
      clip=["#y2025 .soi-h-row h2", ("#y2025 .soi-icard", 1)], pad=30, mw=560, anchor="left", focus="#y2025 .soi-h-row h2"),
 dict(n=4, name="web-4-search", word="Search",
      steps=[("goto", "/search/", 1.5), ("type", "input[type=search], main input[type=text]", "patience"), ("press", "Enter", 2.5),
             ("scroll", "input[type=search], main input[type=text]", 200)],
      clip=["input[type=search], main input[type=text]", ("main mark", 1)], pad=28, mw=540, anchor="left", focus="input[type=search], main input[type=text]", fw=210, lx=80),
 dict(n=5, name="web-5-quotes", word="Quotes",
      steps=[("goto", "/quotes/", 2.0), ("scroll", "button[aria-label='Listen to this quote']", 420)],
      clip=[("anc", "button[aria-label='Listen to this quote']", 260)], pad=20, mw=780, focus="button[aria-label='Listen to this quote']"),
 dict(n=6, name="web-6-quiz-gems", word="Quiz & gems",
      steps=[("goto", "/issues/2026-11/", 1.5), ("scroll", "text=Begin the quiz", 300), ("click", "text=Begin the quiz", 0.9),
             ("type", "#soi-quiz-name", "Amina"), ("click", ".z-start", 1.0), ("right",), ("scroll", ".z-question", 180)],
      clip=[".z-question", ".z-opt.is-right"], pad=28, mw=540, anchor="left", focus=".z-opt.is-right .z-letter"),
 dict(n=7, name="web-7-saved", word="Saved", setup="progress",
      steps=[("goto", "/quotes/", 2.0), ("scroll", "button[aria-label='Listen to this quote']", 420), ("click", "button:has-text('Save')", 0.8),
             ("goto", "/issues/2026-11/", 1.5), ("js", "() => { const t = document.querySelectorAll('.ev-item button.ev-tab')[1]; if (t) t.click(); }"),
             ("wait", 1.0), ("scroll", ART + " .soi-act-save", 300), ("click", ART + " .soi-act-save", 0.8),
             ("goto", "/saved/", 2.0), ("scroll", "#soi-saved-web .soi-h2", 140)],
      clip=[("#soi-saved-web .soi-h2", 0), (".soi-saved-row", 2)], pad=30, mw=560, anchor="left", focus=(".soi-saved-row", 0), fw=300),
 dict(n=8, name="web-8-contact", word="Contact us",
      steps=[("goto", "/", 1.5), ("click", "a:has-text('Contact Us')", 1.5), ("scroll", "#soi-contact", 120),
             ("type", "#soi-contact input[name=name]", "Amina"), ("type", "#soi-contact input[name=email]", "amina@example.com"),
             ("click", "#soi-contact .soi-dd-btn", 0.4), ("click", "#soi-contact li[data-v='A question about an article']", 0.4),
             ("type", "#soi-contact textarea", "I have a question about this issue.")],
      clip=["#soi-contact .soi-cf-step1"], pad=24, mw=700, anchor="left", focus="#soi-contact button[type=submit]"),
]

RECTS = {
 # the "Continue reading" heading on the Saved page and the item under it
 "CONTINUE": r"""() => { const h = [...document.querySelectorAll('main *')].find(e => e.children.length <= 2 && /^\s*Continue reading/i.test(e.textContent) && e.textContent.length < 40 && e.getBoundingClientRect().height > 0);
   if (!h) return null; let a = h.getBoundingClientRect(), n = h.nextElementSibling; while (n && n.getBoundingClientRect().height === 0) n = n.nextElementSibling;
   const b = n ? n.getBoundingClientRect() : a; const x = Math.min(a.x, b.x), y = Math.min(a.y, b.y);
   return [x, y, Math.max(a.right, b.right) - x, Math.max(a.bottom, b.bottom) - y]; }""",
}

# Bottom of the menu bar that stays at the top of the window (crops start below it)
HEADER_JS = r"""() => { let e = document.elementFromPoint(720, 6); for (; e && e !== document.body; e = e.parentElement) {
  const s = getComputedStyle(e); if (s.position === 'fixed' || s.position === 'sticky') { const r = e.getBoundingClientRect(); return r.top <= 1 && r.height < 160 ? r.bottom : 0; } } return 0; }"""

# Icons of other companies (WhatsApp, AI assistants, stores) are hidden before any screenshot.
HIDE_JS = r"""() => { const re = /whatsapp|chatgpt|claude|gemini|perplexity|grok|facebook|youtube|instagram|twitter|linkedin|telegram|google play|app store/i;
  document.querySelectorAll('a, button, .soi-store').forEach(e => {
    const lab = ((e.getAttribute('aria-label') || '') + ' ' + (e.title || '') + ' ' + (e.innerText || '')).trim();
    if (lab && lab.length <= 60 && re.test(lab)) e.querySelectorAll('svg, img').forEach(i => i.style.visibility = 'hidden'); });
  document.querySelectorAll('.cf-turnstile, iframe').forEach(e => e.style.visibility = 'hidden'); }"""

ANC_JS = r"""([sel, minh]) => { let e = document.querySelector(sel); if (!e) return null;
  for (let x = e.parentElement; x && x !== document.body; x = x.parentElement) { const r = x.getBoundingClientRect();
    if (r.height >= minh && r.width >= 300) return [r.x, r.y, r.width, r.height]; } return null; }"""

QUIZ_RIGHT = """() => { const s = [...document.scripts].map(x => x.textContent).find(x => x.includes('var QUESTIONS ='));
   if (!s) return -1; const i = s.indexOf('[', s.indexOf('var QUESTIONS =')); let Q = null, e = i;
   while (!Q && (e = s.indexOf('];', e + 1)) > 0) { try { Q = Function('return ' + s.slice(i, e + 1))(); } catch (x) {} }
   const qs = document.querySelector('.z-question'); if (!Q || !qs) return -1;
   const q = Q.find(x => x.q.trim() === qs.textContent.trim()); if (!q) return -1;
   const right = q.options[q.answer][0].trim();
   return [...document.querySelectorAll('.z-opt')].findIndex(b => (b.querySelector('.z-opt-text') || b).firstChild.textContent.trim() === right); }"""

def loc(page, s):
    if isinstance(s, tuple): return page.locator(s[0] + " >> visible=true").nth(s[1])
    return page.locator(s + " >> visible=true").first

async def box(page, s, log):
    if isinstance(s, tuple) and s[0] == "line":   # first line box of an inline element (a sentence can wrap)
        r = await page.evaluate("([s, n]) => { const e = [...document.querySelectorAll(s)].filter(x => x.getClientRects().length)[n]; if (!e) return null; const q = e.getClientRects()[0]; return [q.x, q.y, q.width, q.height]; }", [s[1], s[2]])
        if not r: log.append(f"!! no line box for {s[1]}")
        return r
    if isinstance(s, tuple) and s[0] == "jsrect":
        r = await page.evaluate(RECTS[s[1]])
        if not r: log.append(f"!! no rect for {s[1]}")
        return r
    if isinstance(s, tuple) and s[0] == "anc":
        r = await page.evaluate(ANC_JS, [s[1], s[2]])
        if not r: log.append(f"!! no ancestor for {s[1]}")
        return r
    try:
        l = loc(page, s); await l.wait_for(state="visible", timeout=5000); b = await l.bounding_box()
        return [b["x"], b["y"], b["width"], b["height"]]
    except Exception as e:
        log.append(f"!! not found: {s} ({str(e)[:70]})"); return None

async def run(page, a, log):
    k = a[0]
    try:
        if k == "goto":
            await page.goto(SITE + a[1], wait_until="load", timeout=60000)
            try: await page.wait_for_load_state("networkidle", timeout=6000)
            except Exception: pass
            await page.add_style_tag(content="html{scroll-behavior:auto!important} *{caret-color:transparent!important}")
            await page.wait_for_timeout(int(1000 * a[2]))
        elif k == "click":
            await loc(page, a[1]).click(timeout=6000); await page.wait_for_timeout(int(1000 * a[2]))
        elif k == "type":
            l = loc(page, a[1]); await l.click(timeout=6000); await l.type(a[2], delay=20); await page.wait_for_timeout(300)
        elif k == "press":
            await page.keyboard.press(a[1]); await page.wait_for_timeout(int(1000 * a[2]))
        elif k == "wait":
            await page.wait_for_timeout(int(1000 * a[1]))
        elif k == "js":
            await page.evaluate(a[1])
        elif k == "scroll":   # bring the element to `a[2]` px below the top of the window
            r = await box(page, a[1], log)
            if r: await page.evaluate(f"scrollBy(0, {r[1] - a[2]:.0f})"); await page.wait_for_timeout(700)
        elif k == "right":
            i = await page.evaluate(QUIZ_RIGHT)
            if i < 0: log.append("!! right answer not found, using the first"); i = 0
            await page.locator(".z-opt").nth(i).click(force=True); await page.wait_for_timeout(1500)
    except Exception as e:
        log.append(f"!! {k} {a[1] if len(a) > 1 else ''}: {str(e)[:120]}")

def fit(r, pad, focus, mw=600, anchor="centre", top=0):
    """A crop of the window's shape around r. Wide content is cut at the right; the focus is kept clear of the
    card's play button, which sits over the left quarter of the window."""
    x, y, w, h = r
    w2, h2 = w + 2 * pad, h + 2 * pad
    if w2 / h2 < ASPECT: w2 = h2 * ASPECT
    else: h2 = w2 / ASPECT
    w2 = min(max(w2, 400), mw); h2 = w2 / ASPECT
    x0 = x - pad if anchor == "left" else x + w / 2 - w2 / 2
    y0 = y - pad if h2 < h + 2 * pad else y + h / 2 - h2 / 2
    if focus:
        fx0, fy0, fx1, fy1 = focus[0], focus[1], focus[0] + focus[2], focus[1] + focus[3]
        if fy1 + 16 > y0 + h2: y0 = fy1 + 16 - h2
        if fy0 - 16 < y0: y0 = fy0 - 16
        if fx1 + 16 > x0 + w2: x0 = min(fx0 - 0.34 * w2, fx1 + 16 - w2)
        frac = ((fx0 + fx1) / 2 - x0) / w2
        if frac < 0.12: x0 -= (0.12 - frac) * w2
    x0 = min(max(x0, 0), VW - w2); y0 = min(max(y0, top), VH - h2)
    return [x0, y0, w2, h2]

async def setup_progress(page):
    await page.goto(SITE + "/issues/2026-11/", wait_until="load", timeout=60000); await page.wait_for_timeout(1500)
    await page.locator(".ev-item button.ev-tab").first.click(); await page.wait_for_timeout(1200)
    await page.locator(".ev-item.is-open .ev-pl-play").first.click(); await page.wait_for_timeout(9500)
    await page.locator(".ev-item.is-open .ev-pl-play").first.click(); await page.wait_for_timeout(1200)

async def capture(pw, sc, log):
    b = await pw.chromium.launch(args=["--autoplay-policy=no-user-gesture-required", "--hide-scrollbars", "--mute-audio"])
    ctx = await b.new_context(viewport={"width": VW, "height": VH}, device_scale_factor=DSF, locale="en-GB")
    await ctx.add_init_script("try{localStorage.setItem('soi-invite-closed', String(Date.now()))}catch(e){}")
    await ctx.route("**/api/contact", lambda r: r.fulfill(status=200, content_type="application/json", body='{"ok":true}'))
    page = await ctx.new_page()
    if sc.get("setup") == "progress":
        try: await setup_progress(page)
        except Exception as e: log.append(f"!! progress setup: {str(e)[:100]}")
    for a in sc["steps"]: await run(page, a, log)
    await page.mouse.move(2, VH - 2)
    await page.evaluate(HIDE_JS); await page.wait_for_timeout(400)
    rs = [r for r in [await box(page, s, log) for s in sc["clip"]] if r]
    fr = await box(page, sc["focus"], log) if sc.get("focus") else None
    if fr and sc.get("fw"): fr[2] = min(fr[2], sc["fw"])
    if rs:
        x0, y0 = min(r[0] for r in rs), min(r[1] for r in rs)
        x1, y1 = max(r[0] + r[2] for r in rs), max(r[1] + r[3] for r in rs)
        top = await page.evaluate(HEADER_JS) if sc["n"] != 1 else 0
        x0 -= sc.get("lx", 0)   # room for labels left of the content
        crop = fit([x0, y0, x1 - x0, y1 - y0], sc["pad"], fr, sc.get("mw", 600), sc.get("anchor", "centre"), top)
    else:
        log.append("!! nothing to crop, using the middle of the window"); crop = fit([VW / 2 - 300, VH / 2 - 260, 600, 520], 0, None)
    full = f"{TMP}/{sc['name']}-full.png"
    await page.screenshot(path=full)
    im = Image.open(full)
    im.crop(tuple(round(v * DSF) for v in (crop[0], crop[1], crop[0] + crop[2], crop[1] + crop[3]))).save(f"{TMP}/{sc['name']}-crop.png")
    await b.close()
    ring = None
    if fr:   # focus box in crop fractions
        a0, b0 = max(fr[0], crop[0]), max(fr[1], crop[1])
        a1, b1 = min(fr[0] + fr[2], crop[0] + crop[2]), min(fr[1] + fr[3], crop[1] + crop[3])
        if a1 - a0 > 0.6 * fr[2] and b1 - b0 > 0.6 * fr[3]:
            ring = [(a0 - crop[0]) / crop[2], (b0 - crop[1]) / crop[3], (a1 - a0) / crop[2], (b1 - b0) / crop[3]]
    log.append(f"crop {[round(v) for v in crop]} ring {ring and [round(v, 3) for v in ring]}")
    return ring

def page_html(sc, ring):
    f = "file://" + ROOT + "/site/fonts/"
    orn = open(ROOT + "/site/brand/ornament.svg").read().replace('fill="#204E60"', 'fill="#D4CC73"')
    rg = ""
    if ring:
        cw, ch = WW, WH - BAR; p = 12
        rx, ry, rw, rh = ring[0] * cw - p, ring[1] * ch - p, ring[2] * cw + 2 * p, ring[3] * ch + 2 * p
        rg = f'<i class="ring" style="left:{rx:.0f}px;top:{ry:.0f}px;width:{rw:.0f}px;height:{rh:.0f}px"></i>'
    return f"""<!doctype html><html><head><meta charset="utf-8">
<link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@600;700&display=block" rel="stylesheet">
<style>
@font-face {{ font-family: Cita; src: url({f}CitaPro-Bold.woff2) format('woff2'); font-weight: 700; }}
@font-face {{ font-family: Cita; src: url({f}CitaPro-Regular.woff2) format('woff2'); font-weight: 400; }}
* {{ margin: 0; box-sizing: border-box; }}
body {{ width: 1280px; height: 720px; overflow: hidden; position: relative; color: #EEEEE5;
  background: radial-gradient(640px 520px at 900px 360px, rgba(212,204,115,.16), rgba(212,204,115,0) 70%), linear-gradient(135deg, #24596C 0%, #204E60 38%, #173A48 100%); }}
.arc {{ position: absolute; border-radius: 50%; border: 1.5px solid rgba(212,204,115,.16); }}
.mark {{ position: absolute; left: 96px; top: 92px; display: flex; align-items: center; gap: 14px; }}
.mark img {{ height: 38px; }}
.mark span {{ font: 700 17px 'Plus Jakarta Sans', sans-serif; letter-spacing: .2em; text-transform: uppercase; color: #D4CC73; }}
.num {{ position: absolute; left: 92px; top: 176px; font: 700 128px/1 Cita, serif; color: #D4CC73; letter-spacing: -.01em; }}
.orn {{ position: absolute; left: 98px; top: 322px; width: 210px; height: 27px; }}
.orn svg {{ width: 100%; height: 100%; }}
.word {{ position: absolute; left: 94px; top: 372px; width: 450px; font: 700 86px/.98 Cita, serif; color: #EEEEE5; letter-spacing: -.01em; }}
.win {{ position: absolute; left: {WX}px; top: {WY}px; width: {WW}px; height: {WH}px; border-radius: 22px; overflow: hidden; background: #fff;
  box-shadow: 0 40px 80px -30px rgba(5,20,28,.75), 0 0 0 1px rgba(255,255,255,.08); }}
.bar {{ height: {BAR}px; background: #EEEEE5; display: flex; align-items: center; gap: 8px; padding-left: 16px; }}
.bar b {{ width: 11px; height: 11px; border-radius: 50%; background: #C9C8B9; }} .bar b:first-child {{ background: #D4CC73; }}
.scr {{ position: relative; width: {WW}px; height: {WH - BAR}px; }}
.scr img {{ display: block; width: 100%; height: 100%; object-fit: cover; }}
.ring {{ position: absolute; border: 5px solid #D4CC73; border-radius: 16px; box-shadow: 0 0 0 7px rgba(212,204,115,.28), 0 10px 30px rgba(23,58,72,.25); }}
</style></head><body>
<i class="arc" style="left:560px;top:-90px;width:900px;height:900px"></i><i class="arc" style="left:680px;top:30px;width:660px;height:660px"></i>
<div class="mark"><img src="file://{ROOT}/site/brand/soi-mark-white.svg" alt=""><span>Website guide</span></div>
<div class="num">{sc['n']:02d}</div>
<div class="orn">{orn}</div>
<div class="word">{html.escape(sc['word'])}</div>
<div class="win"><div class="bar"><b></b><b></b><b></b></div><div class="scr"><img src="file://{TMP}/{sc['name']}-crop.png" alt="">{rg}</div></div>
</body></html>"""

async def main(only):
    os.makedirs(TMP, exist_ok=True)
    report = {}
    async with async_playwright() as pw:
        for sc in SCENES:
            if only and sc["n"] not in only: continue
            log = []
            ring = await capture(pw, sc, log)
            b = await pw.chromium.launch()
            pg = await (await b.new_context(viewport={"width": 1280, "height": 720}, device_scale_factor=2)).new_page()
            hp = f"{TMP}/{sc['name']}.html"; open(hp, "w").write(page_html(sc, ring))
            await pg.goto("file://" + hp, wait_until="networkidle"); await pg.evaluate("document.fonts.ready"); await pg.wait_for_timeout(500)
            await pg.screenshot(path=f"{TMP}/{sc['name']}-2x.png"); await b.close()
            Image.open(f"{TMP}/{sc['name']}-2x.png").convert("RGB").resize((1280, 720), Image.LANCZOS).save(
                f"{OUT}/{sc['name']}.webp", "WEBP", quality=86, method=6)
            report[sc["name"]] = log
            print(sc["name"], *log, sep="\n  ")
    json.dump(report, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "last-run.json"), "w"), indent=1)

if __name__ == "__main__":
    asyncio.run(main([int(x) for x in sys.argv[1:]]))
