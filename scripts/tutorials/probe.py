"""Probe the live site for the website tutorial videos: lists visible buttons/links per page state
and saves a small screenshot of each state into probe/ (pushed to a scratch branch for review)."""
import asyncio, json, os, sys
from playwright.async_api import async_playwright
BASE = os.environ.get("SITE", "https://soi-preview.pages.dev")
OUT = "probe"; os.makedirs(OUT, exist_ok=True)
JS = """() => [...document.querySelectorAll('button,a,[role=button],input,textarea,summary,[role=option],[role=tab]')].filter(e=>{const r=e.getBoundingClientRect();return r.width>0&&r.height>0&&r.bottom>0&&r.top<innerHeight}).map(e=>{const r=e.getBoundingClientRect();return [e.tagName.toLowerCase(),(e.getAttribute('aria-label')||e.innerText||e.value||e.placeholder||'').trim().slice(0,50),e.className.toString().slice(0,40),Math.round(r.x),Math.round(r.y),Math.round(r.width),Math.round(r.height)]})"""
async def dump(page, name):
    await page.wait_for_timeout(800)
    await page.screenshot(path=f"{OUT}/{name}.jpg", type="jpeg", quality=70)
    els = await page.evaluate(JS)
    print(f"=== {name}  url={page.url}  scrollY={await page.evaluate('scrollY')}  h={await page.evaluate('document.body.scrollHeight')}")
    for e in els: print("   ", json.dumps(e))
async def step(page, name, fn):
    try:
        await fn(); await dump(page, name)
    except Exception as e:
        print(f"!!! {name} FAILED: {str(e)[:300]}")
async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(args=["--autoplay-policy=no-user-gesture-required"])
        ctx = await b.new_context(viewport={"width": 1440, "height": 900}, device_scale_factor=1)
        await ctx.add_init_script("try{localStorage.setItem('soi-invite-closed', String(Date.now()))}catch(e){}")
        page = await ctx.new_page()
        page.on("console", lambda m: print("   console:", m.type, m.text[:150]) if m.type in ("error",) else None)
        await step(page, "01-home-tour", lambda: page.goto(BASE + "/?tour=1", wait_until="networkidle"))
        await step(page, "02-home", lambda: page.get_by_role("button", name="Skip tour").click())
        async def hov(): await page.get_by_role("link", name="Archives").first.hover()
        await step(page, "03-archives-hover", hov)
        async def sc(y):
            await page.mouse.move(5, 500); await page.evaluate(f"scrollTo(0,{y})")
        for y in (700, 1400, 2100, 2800, 3500, 4200, 99999):
            await step(page, f"04-home-y{y}", lambda y=y: sc(y))
        # issue page + audio
        await step(page, "05-issue", lambda: page.goto(BASE + "/issues/2026-11/", wait_until="networkidle"))
        async def open1():
            await page.locator(".ev-item button.ev-tab").first.click()
        await step(page, "06-issue-open", open1)
        async def play():
            await page.get_by_role("button", name="Play").first.click(); await page.wait_for_timeout(6000)
            print("   audio state:", await page.evaluate("[...document.querySelectorAll('audio')].map(a=>[a.currentTime,a.paused,a.src.slice(-60)])"))
        await step(page, "07-issue-playing", play)
        await step(page, "08-issue-scrolled", lambda: page.evaluate("scrollBy(0,900)"))
        async def bottom(): await page.evaluate("scrollTo(0, document.body.scrollHeight)")
        await step(page, "09-issue-bottom", bottom)
        await step(page, "10-home-after", lambda: page.goto(BASE + "/", wait_until="networkidle"))
        for path, n in (("/archive/", "11-archive"), ("/search/", "12-search"), ("/quotes/", "13-quotes"), ("/saved/", "14-saved"), ("/contact/", "15-contact"), ("/gems/", "16-gems")):
            await step(page, n, lambda path=path: page.goto(BASE + path, wait_until="networkidle"))
        async def srch():
            await page.goto(BASE + "/search/", wait_until="networkidle")
            await page.locator("input[type=search], input[type=text]").first.fill("patience"); await page.keyboard.press("Enter"); await page.wait_for_timeout(2500)
        await step(page, "17-search-patience", srch)
        await b.close()
asyncio.run(main())
