#!/usr/bin/env python3
"""Browser test of the built website (dist/) against the approved redesign.
    python3 site/build_site.py && python3 site/tests/test_site.py"""
import asyncio, html, json, os, re, subprocess, sys, time
from playwright.async_api import async_playwright
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ISS = json.load(open(ROOT + '/dist/issues.json'))['issues']; LATEST = ISS[-1]
B = 'http://localhost:8764'; res = []
def ok(name, c, info=''):
    res.append((name, bool(c))); print('PASS' if c else 'FAIL', name, info if not c else '')
def words(s): return re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', ' ', s))).strip()
async def main():
    async with async_playwright() as p:
        br = await p.chromium.launch(); ctx = await br.new_context(viewport={'width': 1440, 'height': 900}); errs = []
        await ctx.route('**/*', lambda r: r.continue_() if r.request.url.startswith(B) else r.abort())
        pg = await ctx.new_page(); pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto(B + '/'); await pg.wait_for_timeout(800)
        ok('header: pigeon, logo, slogan on the gradient with the world map', await pg.locator('.soi-hdr img').count() == 3 and 'World-map.svg' in await pg.evaluate("getComputedStyle(document.querySelector('.soi-hdr')).backgroundImage")
           and await pg.evaluate("[...document.querySelectorAll('.soi-hdr img')].every(i=>i.complete&&i.naturalWidth>0)"))
        items = [re.sub(r'\s*▾', '', t).strip() for t in await pg.locator('.soi-menu-list > li > a, .soi-menu-list > li > .soi-menu-top').all_inner_texts()]
        ok('menu items as approved', items == ['Home', 'Archives', 'Quotes', 'About Us', 'Contact Us'], str(items))
        ok('menu: gold bar across the full width, joined to the header, Search / Saved / Sign in on the right', await pg.evaluate("(()=>{const b=document.querySelector('.soi-menubar'),h=document.querySelector('.soi-hdr');return getComputedStyle(b).backgroundColor==='rgb(212, 204, 115)'&&b.offsetWidth===document.documentElement.clientWidth&&Math.abs(b.getBoundingClientRect().top-h.getBoundingClientRect().bottom)<1})()")
           and await pg.locator('.soi-menu-right a').count() == 4)
        # welcome note, word for word against the live home page
        live = open(ROOT + '/sources/site/home.html', encoding='utf-8').read()
        a = live.find('Dear Readers'); lw = words(live[a:live.find('Team Spirit of Islam', a) + 20])
        mine = words(await pg.inner_html('.soi-welcome-text')); mine = re.sub(r'^(.*?:) ', r'\1 ', mine)
        norm = lambda s: re.sub(r'\b\d\. ', '', re.sub(r'\s+', ' ', s.replace(' ,', ',').replace(' :', ':'))).strip()
        ok('welcome note is word for word the live text', norm(lw) == norm(mine), '\n' + norm(lw)[:300] + '\n' + norm(mine)[:300])
        ok('welcome heading', 'Welcome to Spirit of Islam' in await pg.inner_text('.soi-welcome h1') and 'A Magazine for the Journey of Life' in await pg.inner_text('.soi-welcome-sub'))
        heads = await pg.locator('main h2.soi-h, .soi-getapp h2').all_inner_texts()
        ok('home sections in the approved order', [h.split('\n')[0] for h in heads][:4] == ['Our latest issue', 'Quote of the day', 'Latest issues', 'New here? Start with these'] and len(heads) == 7, str(heads))
        ok('latest issue hero + Continue + Quote of the day', f"ISSUE {LATEST['number']}" in (await pg.inner_text('.soi-latest-txt')).upper() and await pg.locator('.soi-latest .soi-act').count() >= 2 and len(await pg.inner_text('#soi-qotd-home blockquote')) > 20 and await pg.locator('#soi-qotd-home .soi-q2-act button').count() >= 4 and await pg.locator('#soi-continue').count() == 1)
        ok('latest issues row: 6 covers', await pg.locator('.soi-home .soi-covers-6 .soi-icard .soi-cover > img').count() == 6)
        ok('footer: credit, CPS social links, Ask AI, no copyright line', 'Md Abullais' in await pg.inner_text('.soi-credit') and await pg.locator('.soi-credit-click').count() == 1 and await pg.locator('.soi-soc a').count() >= 6 and await pg.locator('.soi-ask-ai a.soi-ai').count() == 5 and '©' not in await pg.inner_text('.soi-foot2'))
        # Archives menu
        await pg.hover('.soi-has-mega > .soi-menu-top'); await pg.wait_for_selector('.soi-mega-covers a'); await pg.wait_for_timeout(500)
        ok('Archives menu: every year on the left, covers on the right', await pg.locator('.soi-mega-years button').count() == len({i['year'] for i in ISS}) and await pg.locator('.soi-mega-covers a').count() == len([i for i in ISS if i['year'] == LATEST['year']]))
        await pg.hover('.soi-mega-years button[data-y="2018"]'); await pg.wait_for_timeout(1200)
        ok('  hovering a year shows that year\'s covers', await pg.locator('.soi-mega-covers a').count() == 12 and await pg.evaluate("[...document.querySelectorAll('.soi-mega-covers img')].every(i=>i.complete&&i.naturalWidth>0)"))
        await pg.mouse.move(700, 880)
        await pg.wait_for_timeout(400)
        stay = await pg.evaluate("getComputedStyle(document.querySelector('.soi-mega')).display")
        await pg.evaluate("document.body.click()"); await pg.wait_for_timeout(200)
        gone = await pg.evaluate("getComputedStyle(document.querySelector('.soi-mega')).display")
        ok('Archives menu stays open after the pointer leaves, and closes on a click elsewhere', stay == 'flex' and gone == 'none', f'{stay} / {gone}')
        g = await pg.evaluate("(()=>{const c=document.querySelector('.soi-welcome').getBoundingClientRect(),b=document.querySelector('.soi-menubar').getBoundingClientRect();return {card:Math.round(c.top+scrollY),bar:Math.round(b.bottom+scrollY)}})()")
        ok('desktop: clear space between the menu bar and the welcome card', 60 <= g['card'] - g['bar'] <= 110, json.dumps(g))
        tb = await pg.evaluate("(()=>{const b=document.querySelector('.soi-getapp-watch'),r=b.getBoundingClientRect(),cs=getComputedStyle(b);return {h:Math.round(r.height),w:Math.round(r.width),bg:cs.backgroundImage.slice(0,15),thumb:!!b.querySelector('.soi-gw-thumb img'),video:/video/i.test(b.innerText)}})()")
        await pg.click('.soi-getapp-watch'); await pg.wait_for_selector('.soi-vid video', timeout=5000)
        tb['opens'] = await pg.locator('.soi-vid video').count() == 1
        await pg.click('.soi-vid-x'); await pg.wait_for_timeout(300)
        ok('the 40-second tour is a clear video button that opens the video', tb['h'] >= 64 and tb['bg'].startswith('linear-gradient') and tb['thumb'] and tb['video'] and tb['opens'], json.dumps(tb))
        ok('About Us is one link, no drop-down', await pg.locator('.soi-menu-list > li:nth-child(4) > a[href="/about/"]').count() == 1 and await pg.locator('.soi-menu-list > li:nth-child(4) .soi-sub').count() == 0)
        await pg.mouse.wheel(0, 1500); await pg.wait_for_timeout(300)
        ok('menu bar stays on screen when scrolling (sticky)', await pg.evaluate("document.querySelector('.soi-menu').getBoundingClientRect().top") < 40)
        # every issue has a cover file; archive shows them
        missing = [i['slug'] for i in ISS if not os.path.exists(ROOT + f"/dist/assets/covers/{i['slug']}.webp")]
        ok(f'cover picture for all {len(ISS)} issues', not missing, str(missing))
        await pg.goto(B + '/archive/'); ok('archive: a cover card for every issue', await pg.locator('.soi-icard .soi-cover > img').count() == len(ISS))
        await pg.click('.soi-view [data-view=list]'); ok('archive: list view', await pg.evaluate("document.querySelector('.soi-arch').dataset.view==='list'") and await pg.locator('.soi-icard-meta').first.is_visible())
        # issue page
        await pg.goto(B + '/issues/2019-03/'); await pg.wait_for_selector('.soi-ev .ev-item')
        order = await pg.evaluate("['.soi-hdr','.soi-menubar','.soi-auto-banner','.soi-ev'].map(s=>document.querySelector(s).getBoundingClientRect().top+scrollY)")
        ok('issue page: header, menu, archive banner, then the magazine', order == sorted(order) and 'The Journey of Life' in await pg.inner_text('.soi-auto-banner'), str(order))
        ok('issue page: Save / Share on articles, quiz present', await pg.locator('.soi-ev .soi-acts').count() > 5 and await pg.locator('#soi-quiz').count() == 1)
        await pg.evaluate("document.querySelectorAll('.soi-ev .ev-item')[3].querySelector('.ev-tab').click()"); await pg.wait_for_timeout(900)
        await pg.mouse.wheel(0, 700); await pg.wait_for_timeout(1700); await pg.mouse.wheel(0, 200); await pg.wait_for_timeout(1700)
        await pg.evaluate("document.querySelector('.soi-ev .ev-item.is-open .soi-act-save').click()")
        await pg.goto(B + '/'); await pg.wait_for_timeout(600)
        t = await pg.inner_text('#soi-continue'); ok('home: Continue reading shows the article just read', 'CONTINUE READING' in t.upper() and 'Resume' in t, t[:80])
        await pg.click('.soi-cont-go'); await pg.wait_for_selector('.soi-ev .ev-item.is-open', timeout=5000); ok('  Resume opens that article', 'resume=1' in pg.url)
        await pg.goto(B + '/saved/'); ok('saved page lists the saved article', await pg.locator('#soi-saved-web .soi-saved-row').count() >= 2)
        for u, t in (('/about/', 'Maulana Wahiduddin Khan'), ('/about/', 'The SOI Team'), ('/contact/', 'Contact Us'), ('/signin/', 'Sign in'), ('/search/', 'Search'), ('/quotes/', 'Words to carry with you')):
            await pg.goto(B + u); ok(f'page {u}', t in await pg.inner_text('main'))
        # phones
        m = await ctx.new_page(); await m.set_viewport_size({'width': 390, 'height': 800}); m.on('pageerror', lambda e: errs.append(str(e)))
        await m.goto(B + '/'); await m.click('.soi-menu-toggle'); await m.click('.soi-has-mega > .soi-menu-top'); await m.wait_for_selector('.soi-mega-years button')
        ok('phone: menu opens, Archives lists the years', await m.locator('.soi-mega-years button').count() >= 14 and await m.locator('.soi-menu-list').is_visible())
        # phones: Your reading charts sit beside their words; app mockups show the page top below the camera; #soi-tutorials link
        YOU = """(()=>{const r=s=>{const e=document.querySelector(s);return e?e.getBoundingClientRect():null};const o={};
          for(const [k,c,t] of [['prog','.soi-you-prog .soi-ring','.soi-you-prog .soi-you-txt'],['mix','.soi-you-mix .soi-donut','.soi-you-mix .soi-legend']]){
            const a=r(c),b=r(t),card=document.querySelector(c).closest('.soi-you-card');const cb=card.getBoundingClientRect();
            o[k]={side:a.right<=b.left,stack:a.bottom<=b.top,centred:Math.abs((a.left+a.right)/2-(cb.left+cb.right)/2)<3,inside:b.right<=cb.right-10&&a.left>=cb.left+10,over:card.scrollWidth>card.clientWidth+1,chart:Math.round(a.width),txt:Math.round(b.width),fit:[...document.querySelector(c).querySelectorAll('b,small')].every(x=>x.getBoundingClientRect().width<=(x.tagName==='SMALL'?.6:.7)*a.width)}}
          return o})()"""
        PHONE = """[...document.querySelectorAll('.soi-phone')].map(p=>{const s=p.querySelector('.soi-phone-scr'),i=s.querySelector('img'),a=getComputedStyle(p,'::after');
          return {img:i.offsetTop-parseFloat(getComputedStyle(p).paddingTop),isl:Math.round(parseFloat(a.top)+parseFloat(a.height)-parseFloat(getComputedStyle(p).paddingTop)),w:s.offsetWidth,loaded:i.complete&&i.naturalWidth>0,fr:parseFloat(getComputedStyle(p).borderTopLeftRadius),pad:parseFloat(getComputedStyle(p).paddingTop),sr:parseFloat(getComputedStyle(s).borderTopLeftRadius)}})"""
        await m.goto(B + '/'); await m.wait_for_timeout(500)
        await m.evaluate("document.querySelector('#soi-you').scrollIntoView()"); await m.wait_for_timeout(600)
        lay = {}
        for w in (320, 360, 390, 430):
            await m.set_viewport_size({'width': w, 'height': 800}); await m.wait_for_timeout(250); lay[w] = await m.evaluate(YOU)
        print('   your reading layout:', json.dumps(lay))
        ok('phone: Your reading charts beside their words at 360-430 px', all(lay[w][k]['side'] and lay[w][k]['fit'] and lay[w][k]['inside'] and not lay[w][k]['over'] for w in (360, 390, 430) for k in ('prog', 'mix')), json.dumps(lay))
        ok('phone: at 320 px the charts sit centred above their words', all(lay[320][k]['stack'] and lay[320][k]['fit'] and lay[320][k]['centred'] and not lay[320][k]['over'] for k in ('prog', 'mix')), json.dumps(lay[320]))
        ph = {}
        for w in (360, 390, 430, 1280):
            await m.set_viewport_size({'width': w, 'height': 800}); await m.evaluate("document.querySelector('.soi-getapp-art').scrollIntoView()"); await m.wait_for_timeout(500); ph[w] = await m.evaluate(PHONE)
        print('   app mockups:', json.dumps(ph))
        ok('app mockups: the page picture starts below the camera, with a status bar above it', all(len(v) == 2 and all(x['img'] >= x['isl'] + 2 and x['img'] >= .12 * x['w'] for x in v) for v in ph.values()), json.dumps(ph))
        ok('app mockups: the screen corners follow the frame (no gap or overlap at the corners)', all(abs(x['sr'] + x['pad'] - x['fr']) <= 1.5 for v in ph.values() for x in v), json.dumps(ph))
        await m.set_viewport_size({'width': 390, 'height': 800}); await m.goto(B + '/'); await m.wait_for_timeout(400)
        g = await m.evaluate("(()=>{const c=document.querySelector('.soi-welcome').getBoundingClientRect(),b=document.querySelector('.soi-menubar').getBoundingClientRect();return {card:Math.round(c.top),bar:Math.round(b.bottom),pad:parseFloat(getComputedStyle(document.querySelector('.soi-welcome')).paddingTop)}})()")
        ok('phone: comfortable space between the menu bar and the welcome card, no odd strip', 32 <= g['card'] - g['bar'] <= 56 and g['pad'] <= 28 and await m.evaluate("getComputedStyle(document.querySelector('main > .soi-welcome-band')).marginTop") == '0px', json.dumps(g))
        await m.evaluate("document.querySelector('.soi-getapp-watch').scrollIntoView({block:'center'})"); await m.wait_for_timeout(200)
        tb = await m.evaluate("(()=>{const b=document.querySelector('.soi-getapp-watch'),r=b.getBoundingClientRect(),p=b.parentElement.getBoundingClientRect();return {h:Math.round(r.height),w:Math.round(r.width),inside:r.right<=p.right+1&&r.left>=p.left-1}})()")
        await m.click('.soi-getapp-watch'); await m.wait_for_selector('.soi-vid video', timeout=5000); tb['opens'] = True
        await m.click('.soi-vid-x'); await m.wait_for_timeout(300)
        ok('phone: the tour button is full and easy to tap, and opens the video', tb['h'] >= 64 and tb['w'] >= 280 and tb['inside'], json.dumps(tb))
        lq = await m.evaluate("[...document.querySelectorAll('.soi-latest .soi-cover, .soi-covers .soi-cover')].map(c=>c.classList.contains('soi-cover-lq')&&/^url\\(data:image\\/webp/.test(c.style.getPropertyValue('--lq').trim()))")
        ok('issue covers: a blurred preview of each cover is in the page, so it shows at once', len(lq) >= 7 and all(lq), json.dumps(lq))
        for w in (390, 1280):
            await m.set_viewport_size({'width': w, 'height': 800}); await m.goto(B + '/#soi-tutorials'); await m.wait_for_timeout(1500)
            g = await m.evaluate("(()=>{const h=document.querySelector('#soi-tutorials h2').getBoundingClientRect(),b=document.querySelector('.soi-menubar').getBoundingClientRect();return {h:Math.round(h.top),bar:Math.round(b.bottom),tour:!!document.querySelector('.soi-tour')}})()")
            ok(f'link /#soi-tutorials opens at the tutorial videos ({w} px)', g['bar'] <= g['h'] <= g['bar'] + 60 and not g['tour'], json.dumps(g))
        bad = []
        pages = ('/', '/archive/', '/issues/' + LATEST['slug'] + '/', '/issues/2013-01/', '/about/', '/quotes/', '/search/', '/saved/', '/contact/')
        for w in (320, 360, 390, 768, 981, 1100, 1280):
            await m.set_viewport_size({'width': w, 'height': 800})
            for u in pages:
                await m.goto(B + u); await m.wait_for_timeout(350)
                sw = await m.evaluate("document.documentElement.scrollWidth")
                if sw > w: bad.append((w, u, sw))
            if w < 981:
                await m.goto(B + '/'); await m.click('.soi-menu-toggle'); await m.wait_for_timeout(200)
                sw = await m.evaluate("document.documentElement.scrollWidth")
                if sw > w: bad.append((w, 'menu open', sw))
        ok(f'no sideways scroll 320–1280 on {len(pages)} pages', not bad, str(bad))
        ok('no script errors', not errs, str(errs[:3]))
        await br.close()
srv = subprocess.Popen([sys.executable, '-m', 'http.server', '8764', '-d', ROOT + '/dist'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); time.sleep(1)
try: asyncio.run(main())
finally: srv.terminate()
print(sum(1 for r in res if r[1]), 'of', len(res), 'passed'); sys.exit(0 if all(r[1] for r in res) else 1)
