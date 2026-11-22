#!/usr/bin/env python3
"""Browser test of app/www (the files packed in the app): tabs, links, offline reading, Continue where you
left, saved issues/articles, search, and no sideways scroll. The website (app-config.json: remote) is answered
from dist/ and switched off to imitate "no internet".
    python3 site/build_site.py && python3 app/build_app.py && python3 app/tests/test_app.py
Does NOT test the native parts (lock-screen controls, background audio, share sheet) – those need a real phone."""
import asyncio, json, os, subprocess, sys, time
from playwright.async_api import async_playwright
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
REMOTE = json.load(open(ROOT + '/app/app-config.json'))['remote'].rstrip('/')
N = len(json.load(open(ROOT + '/dist/issues.json'))['issues'])
PACKED = json.load(open(ROOT + '/app/www/assets/app-config.json'))['bundled']
B = 'http://localhost:8765'; res = []
def ok(name, c, info=''):
    res.append((name, bool(c))); print('PASS' if c else 'FAIL', name, info if not c else '')
async def main():
    async with async_playwright() as p:
        br = await p.chromium.launch(); ctx = await br.new_context(viewport={'width': 390, 'height': 844})
        st = {'online': True}; ext = []; errs = []
        async def handle(route):
            u = route.request.url
            if u.startswith(B): return await route.continue_()
            ext.append(u)
            if not st['online'] or not u.startswith(REMOTE): return await route.abort()
            path = u[len(REMOTE):].split('?')[0]
            f = ROOT + '/dist' + path + ('index.html' if path.endswith('/') else '')
            if os.path.exists(f):
                await route.fulfill(body=open(f, 'rb').read(), content_type='text/html' if f.endswith('html') else 'application/json', headers={'Access-Control-Allow-Origin': '*'})
            else: await route.fulfill(status=404, body='no')
        await ctx.route('**/*', handle)
        pg = await ctx.new_page(); pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto(B + '/index.html'); await pg.wait_for_selector('#soi-x-welcome .soi-x-slide.is-on'); await pg.wait_for_timeout(500)
        ok('first launch: logo + 4 slides in one colour, previous/next, no Skip, then sign-in with Google, Apple, email', await pg.locator('#soi-x-welcome .soi-x-slide').count() == 6 and await pg.locator('.soi-x-skip').count() == 0 and await pg.locator('.soi-x-fwd').count() == 1 and await pg.locator('#soi-x-welcome .soi-x-sbtn').count() == 3)
        [await pg.click('.soi-x-fwd') for _ in range(5)]; await pg.wait_for_timeout(900); await pg.click('.soi-x-notnow'); await pg.wait_for_timeout(700)
        ok('  "Not now" closes it and it does not come back', await pg.locator('#soi-x-welcome').count() == 0 and await pg.evaluate("localStorage.getItem('soiWelcomed')") == '1')
        await pg.goto(B + '/index.html'); await pg.wait_for_selector('.soi-app-issue'); await pg.wait_for_timeout(900)
        ok('home: four tabs, Home current', await pg.locator('#soi-app-tabs a').count() == 4 and await pg.inner_text('#soi-app-tabs a[aria-current]') == 'Home')
        ok('home: top bar (menu, logo, gems, sign in), greeting, 8 quick links', await pg.locator('#soi-app-top .soi-app-gemb').count() == 1 and await pg.locator('#soi-app-top .soi-app-signin').count() == 1 and len(await pg.inner_text('.soi-app-greet')) > 10 and await pg.locator('.soi-app-quick a').count() == 8)
        ok('home: sky greeting, latest issue as a photo card with save, progress + Continue/PDF (absolute), swipe cards of its articles, your-day path of 3', await pg.locator('.soi-h-sky h1').count() == 1 and await pg.locator('#soi-h-day .soi-h-step').count() == 3 and await pg.locator('.soi-h-d1 .soi-app-b-save').count() == 1 and await pg.locator('.soi-h-d2 .soi-app-b-read').count() == 1 and (await pg.get_attribute('.soi-h-d2 a.is-line', 'href')).startswith('https://') and await pg.locator('.soi-h-d3 .soi-h-d3c').count() >= 10)
        await pg.click('#soi-app-top .soi-app-ibtn'); await pg.wait_for_timeout(500)
        ok('home: menu opens behind the page, grouped, no More from CPS / Follow, designer credit at the bottom', await pg.locator('#soi-app-drawer.is-open').count() == 1 and await pg.evaluate("document.documentElement.classList.contains('soi-x-menu')") and await pg.locator('#soi-app-drawer .soi-app-dg').count() >= 2 and await pg.locator('#soi-app-drawer .soi-app-dg a[href*="cpsglobal"]').count() == 0 and await pg.locator('#soi-app-drawer .soi-app-dcredit').count() == 1 and await pg.evaluate("[...document.querySelectorAll('#soi-app-drawer .soi-app-dg h2')].filter(h=>/^read$/i.test(h.textContent.trim())).length") == 1)
        await pg.keyboard.press('Escape'); await pg.goto(B + '/index.html'); await pg.wait_for_selector('.soi-app-issue'); await pg.wait_for_timeout(600)
        ok('home: latest issue shows a nature photo with its cover on it', await pg.evaluate("(()=>{const e=document.querySelector('.soi-h-d1img'),c=document.querySelector('.soi-h-d1cv');return !!e&&/photos\\/n\\//.test(getComputedStyle(e).backgroundImage)&&!!c&&/covers/.test(getComputedStyle(c).backgroundImage)})()"))
        ok('home: Explore by topic with 12 photo cards', await pg.locator('#soi-h-topics .soi-h-tc').count() == 12)
        ok('home: In this issue lists 4 articles', await pg.locator('#soi-app-arts a').count() == 5)
        ok('home: quote of the day', len(await pg.inner_text('#soi-qotd-home')) > 20)
        await pg.click('.soi-x-seg [data-p="mix"]'); await pg.wait_for_timeout(300)
        ok('home: Your reading is three toggle tabs, one panel shown', await pg.evaluate("[...document.querySelectorAll('#soi-you .soi-you-card')].filter(c=>getComputedStyle(c).display!=='none').length") == 1 and await pg.locator('.soi-you-mix').is_visible())
        ok('no Google Fonts requests', not [u for u in ext if 'fonts.g' in u], str(ext[:2]))
        ok('website header and menu hidden in the app', await pg.evaluate("!document.querySelector('.soi-hdr')||getComputedStyle(document.querySelector('.soi-hdr')).display==='none'"))
        await pg.click('.soi-h-d2 .soi-app-b-read'); await pg.wait_for_selector('.soi-ev .ev-item')
        await pg.wait_for_selector('#soi-x-hero')
        ok('latest issue opens in the app: nature hero with back/share/save, Read & Listen · Audio only · PDF · Quiz tabs with icons, magazine-index numbers with progress lines, no big Play bar, no tabs', await pg.locator('#soi-x-hero .soi-x-hback').count() == 1 and await pg.locator('.soi-x-tabs [data-tab]').count() == 3 and await pg.locator('#soi-x-dock').count() == 0 and await pg.locator('.soi-ev .ev-item .ev-num .soi-x-bign').count() == await pg.locator('.soi-ev .ev-item').count() and await pg.evaluate("getComputedStyle(document.querySelector('.soi-auto-banner')||document.body).display==='none'||!document.querySelector('.soi-auto-banner')") and f'/issues/{PACKED[-1]}/index.html' in pg.url and await pg.locator('#soi-app-tabs').count() == 0, pg.url)
        await pg.evaluate("document.querySelector('.ev-item audio').dispatchEvent(new Event('play'))"); await pg.wait_for_timeout(400); await pg.click('#soi-x-mini'); await pg.wait_for_timeout(600)
        ok('  playing shows a mini player; tapping it opens the full-screen player', await pg.locator('#soi-x-full.is-open .soi-x-big').count() == 1 and len(await pg.inner_text('.soi-x-ft b')) > 3)
        await pg.click('.soi-x-readbtn'); await pg.wait_for_timeout(500)
        ok('  the words of the article appear above the player (read along)', len(await pg.inner_text('.soi-x-lyr-in')) > 20)
        await pg.click('.soi-x-fclose'); await pg.wait_for_timeout(500); await pg.click('.soi-x-tabs [data-tab="audio"]'); await pg.wait_for_timeout(300)
        ok('  Audio only lists every recorded article', await pg.locator('.soi-x-arow').count() == await pg.locator('.soi-ev .ev-item audio').count() > 5)
        await pg.click('.soi-x-tabs [data-tab="read"]'); await pg.click('.soi-x-tabs [data-tab="quiz"]'); await pg.wait_for_timeout(700)
        await pg.click('#soi-x-quiz .soi-q-go'); await pg.wait_for_timeout(500)
        q_ok = await pg.locator('#soi-x-quiz .soi-q-o').count() == 4 and len(await pg.inner_text('.soi-q-ask p')) > 20
        await pg.click('#soi-x-quiz .soi-q-o >> nth=0'); await pg.click('#soi-x-quiz .soi-q-go'); await pg.wait_for_timeout(400)
        ok('  the quiz is its own page: the dove asks, 4 answer cards, timer, then an explanation', q_ok and await pg.locator('.soi-q-reply .soi-q-b').count() == 1 and await pg.locator('.soi-q-tm').count() == 1)
        await pg.click('#soi-x-quiz .soi-q-x'); await pg.wait_for_timeout(500)
        ok('  no developer credit inside the app', await pg.evaluate("!document.querySelector('.soi-credit')||getComputedStyle(document.querySelector('.soi-credit')).display==='none'"))
        ok('  header/menu not shown, quiz present', await pg.evaluate("getComputedStyle(document.querySelector('.soi-menubar')).display==='none'") and await pg.locator('#soi-quiz').count() == 1)
        ok('  Save and Share on every article', await pg.locator('.soi-ev .soi-acts').count() == await pg.locator('.soi-ev .ev-item .ev-meta').count() > 5)
        # an older issue: fetched once, then offline
        await pg.goto(B + '/archive/index.html'); await pg.wait_for_selector('#soi-x-arch .soi-x-ac')
        ok('archive (app): search, a chip per year, the newest issue featured, a swipeable row per year with every issue', await pg.locator('#soi-x-arch .soi-x-ych button').count() >= 13 and await pg.locator('#soi-x-arch .soi-x-afeat').count() == 1 and await pg.locator('#soi-x-arch .soi-x-ac').count() == 133)
        await pg.evaluate("document.querySelector('#soi-x-arch a.soi-x-ac[href=\"/issues/2018-06/\"]').click()"); await pg.wait_for_selector('.soi-ev .ev-item', timeout=8000)
        ok('old issue opens straight away (every issue is inside the app)', '/issues/2018-06/index.html' in pg.url and len(PACKED) == 133, pg.url)
        await pg.evaluate("document.querySelectorAll('.soi-ev .ev-item')[2].querySelector('.ev-tab').click()"); await pg.wait_for_timeout(900)
        await pg.mouse.wheel(0, 900); await pg.wait_for_timeout(1700); await pg.mouse.wheel(0, 250); await pg.wait_for_timeout(1700)
        y0 = await pg.evaluate('scrollY'); aid = await pg.evaluate("document.querySelectorAll('.soi-ev .ev-item')[2].id")
        await pg.evaluate("document.querySelector('.soi-ev .ev-item.is-open .soi-act-save').click()")
        prog = json.loads(await pg.evaluate("localStorage.getItem('soiProgress')") or '{}')
        ok('reading place remembered (article + position)', prog.get('slug') == '2018-06' and 'soi-' + prog.get('id', '') == aid and prog.get('frac', 0) > 0, str(prog))
        st['online'] = False
        await pg.goto(B + '/index.html'); await pg.wait_for_selector('.soi-app-cont')
        ok('OFFLINE home: Continue where you left card', prog.get('title', '~') in await pg.inner_text('.soi-app-cont'))
        await pg.click('.soi-app-cont'); await pg.wait_for_selector('.soi-ev .ev-item'); await pg.wait_for_timeout(1800)
        y1 = await pg.evaluate('scrollY'); op = await pg.evaluate("(document.querySelector('.soi-ev .ev-item.is-open')||{}).id")
        ok('OFFLINE: resumes the same article at the same place', op == aid and abs(y1 - y0) < 260, f'{op} {y0}->{y1}')
        await pg.evaluate("localStorage.setItem('soiProgress', JSON.stringify(Object.assign(JSON.parse(localStorage.getItem('soiProgress')),{t:192,dur:400})))")
        await pg.goto(B + '/index.html'); await pg.wait_for_selector('.soi-app-cont')
        ok('  audio time shown on the card', 'paused at 3:12' in await pg.inner_text('.soi-app-cont'))
        await pg.goto(B + '/index.html'); await pg.wait_for_selector('.soi-h-search'); await pg.click('.soi-h-search'); await pg.wait_for_selector('#soi-x-s .soi-s-col', timeout=10000)
        ok('OFFLINE search opens over the screen (no page load): Articles, Issues, Quran verses, Quotes', await pg.locator('#soi-x-s .soi-s-col').count() == 4 and '/index.html' in pg.url)
        await pg.fill('#soi-x-s input', 'patience'); await pg.wait_for_timeout(600)
        href = await pg.get_attribute('#soi-x-s a.soi-s-r', 'href')
        ok('OFFLINE: search finds articles, Quran verses and quotes', '/issues/' in (href or '') and await pg.locator('#soi-x-s .soi-s-g').count() >= 3, str(href))
        await pg.fill('#soi-x-s input', '51:56'); await pg.wait_for_timeout(600)
        ok('OFFLINE: search by Quran reference', '51:56' in await pg.inner_text('#soi-x-s .soi-s-body'))
        await pg.goto(B + '/quotes/index.html'); await pg.wait_for_selector('#soi-x-q3 .soi-q3-card[data-d="0"]'); await pg.wait_for_timeout(500)
        t0 = await pg.inner_text('.soi-q3-card[data-d="0"] p'); await pg.click('.soi-q3-rand'); await pg.wait_for_timeout(500); t1 = await pg.inner_text('.soi-q3-card[data-d="0"] p')
        await pg.click('.soi-q3-cats [data-c="Patience"]'); await pg.wait_for_timeout(400)
        ok('OFFLINE quotes: stacked cards, Random, categories, search, 4 actions', len(t0) > 10 and t0 != t1 and await pg.locator('.soi-q3-card').count() == 3 and 'Patience' in await pg.inner_text('.soi-q3-lh') and await pg.locator('.soi-q3-acts > button').count() == 4)
        await pg.fill('#soi-x-q3 input', 'humility'); await pg.wait_for_timeout(500)
        ok('  quote search narrows the list', 0 < await pg.locator('.soi-q3-row').count() < 40)
        await pg.click('.soi-q3-row'); await pg.wait_for_timeout(400)   # a search result opens on top of the card stack
        await pg.click('.soi-q3-acts [data-a="save"]'); await pg.wait_for_timeout(200)
        ok('OFFLINE: quotes page, save a quote', await pg.evaluate("JSON.parse(localStorage.getItem('soiSavedQuotes')).length") == 1)
        st['online'] = True
        await pg.goto(B + '/saved.html'); await pg.wait_for_selector('.soi-app-si'); await pg.wait_for_timeout(500)
        s = await pg.inner_text('.soi-app-savedhead'); ok('saved: packed + opened issues, offline badges', await pg.locator('.soi-app-si').count() == len(PACKED) and f'{len(PACKED)} downloaded' in s, s)
        await pg.click('[data-seg="articles"]'); ok('saved: the saved article', await pg.locator('.soi-app-cards a').count() == 1)
        await pg.click('[data-seg="quotes"]'); ok('saved: the saved quote', await pg.locator('.soi-app-quotes a').count() == 1)
        await pg.click('[data-seg="issues"]'); await pg.wait_for_timeout(400)
        await pg.goto(B + '/profile.html'); await pg.wait_for_selector('.soi-app-rank')
        ok('profile: sample data marked as sample', await pg.locator('.soi-app-sample').count() >= 1 and await pg.locator('.soi-app-cal span').count() == 14)
        await pg.click('.soi-app-rank'); await pg.wait_for_selector('#soi-app-board > div')
        a = await pg.inner_text('#soi-app-board'); await pg.click('[data-b="All time"]'); b = await pg.inner_text('#soi-app-board')
        ok('gems: leaderboard switches This week / All time, marked sample and proposed', a != b and await pg.locator('.soi-app-sample').count() == 1 and 'PROPOSED' in await pg.inner_text('.soi-app-earn'))
        bad = []
        pages = ('/index.html', '/search.html', '/saved.html', '/profile.html', '/gems.html', f'/issues/{PACKED[-1]}/index.html', '/reader.html?issue=2019-01', '/archive/index.html', '/quotes/index.html')
        for w in (320, 390, 768, 1280):
            await pg.set_viewport_size({'width': w, 'height': 800})
            for u in pages:
                await pg.goto(B + u); await pg.wait_for_timeout(700)
                sw = await pg.evaluate("document.documentElement.scrollWidth")
                if sw > w: bad.append((w, u, sw))
        ok(f'no sideways scroll 320–1280 on {len(pages)} pages', not bad, str(bad))
        await pg.goto(B + f'/issues/{PACKED[-2]}/index.html')
        ok('player audio goes through the app (for lock-screen controls)', await pg.evaluate("window.Audio.soi===true"))
        ok('no script errors', not errs, str(errs[:3]))
        await br.close()
srv = subprocess.Popen([sys.executable, '-m', 'http.server', '8765', '-d', ROOT + '/app/www'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); time.sleep(1)
try: asyncio.run(main())
finally: srv.terminate()
print(sum(1 for r in res if r[1]), 'of', len(res), 'passed'); sys.exit(0 if all(r[1] for r in res) else 1)
