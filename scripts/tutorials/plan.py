"""The 8 website tutorial videos: voice takes, captions and the shots filmed on the live site.

Captions: [words in brackets] are shown in gold. Each voice line is one row of LINES:
  (voice file stem, caption text, [actions])
The voice files come from the "video-vo" artifacts of two runs of soi-video-vo.yml (voice Charon):
  run 48966788130 (all lines, folder vo1/) and run 48967514340 (two lines recorded again, folder vo2/).
Actions are filmed in order from the moment their line starts (see film.py for what each one does).
"""
OPEN, GAP, TAIL, END = 2.6, 0.45, 1.0, 3.8       # opening card, gap between lines, hold after the voice, end card (s)
BODY_START = OPEN - 0.4                            # the site fades in under the end of the opening
VO_START = OPEN + 0.3

# Selectors used more than once
NAV_LINKS = ["a.soi-menu-top", "a:has-text('Contact Us')"]
ICONS = ["a.soi-menu-ico[aria-label='Search']", "a.soi-gem-ico"]
ART = ".ev-item.is-open"

VIDEOS = [
 dict(n=1, name="web-1-tour", title="A quick tour", setup="progress", lines=[
  ("vo1/web1-line01-B", "Welcome to Spirit of Islam. Let's find your way around.", [
     ("goto", "/?tour=1", 2.2), ("cam", 1.0, None, 0), ("cam", 1.12, ".soi-tour-card", 3.6)]),
  ("vo1/web1-line02-B", "On your first visit, a one-minute [tour] offers to guide you. [Start it], or [skip it].", [
     ("cam", None, ".soi-tour-card", 1.0), ("move", ".soi-tour-next", 1.1), ("wait", 0.9),
     ("click", ".soi-tour-skip", 0.8, 0.6), ("cam", 1.0, None, 1.0)]),
  ("vo1/web1-line03-C", "The [gold menu] takes you to [Archives], [Quotes], [About Us] and [Contact Us].", [
     ("cam", None, NAV_LINKS, 1.0), ("move", "a.soi-menu-top", 0.7), ("move", "a:has-text('Quotes')", 0.8),
     ("move", "a:has-text('About Us')", 0.8), ("move", "a:has-text('Contact Us')", 0.8)]),
  ("vo1/web1-line04-A", "[Search], [Saved] and [Gems] sit on the right.", [
     ("cam", None, ICONS, 0.9), ("move", "a.soi-menu-ico[aria-label='Search']", 0.7),
     ("move", "a.soi-menu-ico[aria-label='Saved']", 0.7), ("move", "a.soi-gem-ico", 0.7)]),
  ("vo1/web1-line05-A", "Our [latest issue] comes first. Tap the [magazine] to turn it over.", [
     ("cam", 1.0, None, 0.8), ("cursor", False), ("scroll", ".soi-latest", 1.3, 90), ("cam", None, ".soi-latest", 0.8),
     ("cursor", True), ("click", ".soi-book-scene", 0.8, 0), ("live", 1.3, 12)]),
  ("vo1/web1-line06-A", "[Continue reading] takes you back to where you stopped.", [
     ("cam", None, "#soi-continue", 0.9), ("move", "#soi-continue .soi-cont-go", 0.9)]),
  ("vo2/fix1-line02-B", "Scroll on for the [Quote of the day], [topics] to read by, and short [guides]. The [app] is coming soon.", [
     ("cam", 1.0, None, 0.7), ("cursor", False), ("scroll", ".soi-qotd-sec", 1.2, 70), ("wait", 0.5),
     ("scroll", ".soi-guides", 1.4, 120), ("wait", 0.6), ("scroll", ".soi-getapp", 1.2, 110), ("cam", None, ".soi-getapp-txt h2", 0.9)]),
  ("vo1/web1-line09-C", "And at the bottom, you can [ask an AI] about Spirit of Islam.", [
     ("cam", 1.0, None, 0.6), ("scroll", "bottom", 1.5), ("cam", None, ".soi-ai", 1.0), ("spot", ".soi-ai", 0.6)]),
 ]),
 dict(n=2, name="web-2-read-along", title="Read and listen with read-along", lines=[
  ("vo1/web2-line01-A", "Open an [issue] to see every article in it.", [
     ("goto", "/issues/2026-11/", 0), ("cursor", False), ("scroll", ".ev-item", 1.4, 80), ("cam", 1.1, ".ev-item", 1.2)]),
  ("vo1/web2-line02-C", "Tap a [title] to open one. Press [Play].", [
     ("cursor", True), ("click", ".ev-item button.ev-tab", 0.7, 0), ("live", 1.1, 10),
     ("cam", None, ART + " .ev-pl-play", 0.6, 1.6), ("click", ART + " .ev-pl-play", 0.6, 0.3)]),
  ("vo1/web2-line03-B", "The sentence being read glows [gold], and the page follows along.", [
     ("cam", 1.25, ART + " .ev-s", 0.9), ("cursor", False), ("live", 4.6, 8)]),
  ("vo1/web2-line04-B", "Tap any [sentence] to listen from there.", [
     ("cursor", True), ("click", (ART + " .ev-s", 7), 0.8, 0), ("live", 1.6, 8)]),
  ("vo1/web2-line05-A", "Go [back] or [forward] ten seconds at a time.", [
     ("cursor", False), ("scroll", ART + " .ev-pl-play", 0.7, 220), ("cursor", True),
     ("cam", None, [ART + " .ev-pl-back", ART + " .ev-pl-dl"], 0.6, 2.2),
     ("click", ART + " .ev-pl-back", 0.5, 0.3), ("click", ART + " .ev-pl-fwd", 0.5, 0.3)]),
  ("vo1/web2-line06-A", "[Speed] lets you listen from three-quarter speed up to double.", [
     ("click", ART + " .ev-pl-speed", 0.5, 0.5), ("camvis", 1.0, "Follow the text"), ("move", "button.ev-pl-sp:has-text('0.75')", 0.6), ("move", "button.ev-pl-sp:has-text('Fastest')", 0.9)]),
  ("vo2/fix2-line02-C", "[Follow the text] and [Play the next article] are both on. [Download] saves the audio.", [
     ("move", "button.ev-pl-o-follow", 0.6), ("move", "button.ev-pl-o-next", 0.8), ("wait", 0.6),
     ("press", "Escape"), ("cam", None, [ART + " .ev-pl-back", ART + " .ev-pl-dl"], 0.6, 2.2), ("move", ART + " .ev-pl-dl", 0.7)]),
  ("vo1/web2-line09-C", "Scroll away, and the [player] waits at the bottom.", [
     ("cam", 1.0, None, 0.6), ("cursor", False), ("scroll", "+1300", 1.6), ("cam", 1.5, (0, 760, 1440, 140), 0.8)]),
  ("vo1/web2-line10-B", "[Save] and [Share] sit beside the author's name.", [
     ("cam", 1.0, None, 0.5), ("scroll", ART + " .soi-act-save", 1.0, 260), ("cursor", True),
     ("cam", None, [ART + " .soi-act-save", ART + " .soi-act-share"], 0.7, 2.6), ("move", ART + " .soi-act-save", 0.6), ("move", ART + " .soi-act-share", 0.5)]),
 ]),
 dict(n=3, name="web-3-archive", title="Find any issue in the Archive", lines=[
  ("vo1/web3-line01-C", "Every issue since [January 2013] is in the [Archive].", [
     ("goto", "/", 0), ("cam", 1.0, None, 0), ("cam", 1.15, NAV_LINKS, 3.5)]),
  ("vo1/web3-line02-A", "Point to [Archives] in the menu. Choose a [year], and its covers appear.", [
     ("hover", "a.soi-menu-top", 0.7, 0.6), ("cam", None, ["a.soi-mega-all", "nav button:has-text('2013')", "a.soi-menu-top"], 0.8, 1.4),
     ("hover", "nav button:has-text('2019')", 0.8, 0.5), ("wait", 0.5), ("hover", "nav button:has-text('2015')", 0.7, 0.5)]),
  ("vo1/web3-line03-B", "Or open the [Archive page] itself. Tap a [year] to jump to it.", [
     ("click", "a.soi-mega-all", 0.6, 1.0), ("cam", 1.0, None, 0), ("cursor", False), ("scroll", "a:has-text('2026')", 0.9, 200), ("cursor", True),
     ("cam", 1.3, "a:has-text('2018')", 0.6), ("click", "a:has-text('2018')", 0.5, 0), ("live", 1.0, 10), ("cam", 1.0, None, 0.6)]),
  ("vo1/web3-line04-A", "Switch between [Grid] and [List], whichever suits you.", [
     ("cursor", False), ("scroll", "button:has-text('List')", 0.8, 330), ("cursor", True), ("cam", None, ["button:has-text('Grid')", "button:has-text('List')"], 0.5, 2.0),
     ("click", "button:has-text('List')", 0.5, 0.5), ("cam", 1.0, None, 0.6), ("wait", 0.4), ("click", "button:has-text('Grid')", 0.6, 0.5)]),
  ("vo1/web3-line05-A", "As you scroll, the [year] stays at the top.", [
     ("cursor", False), ("cam", 1.3, (0, 0, 1440, 560), 0.7), ("scroll", "+1600", 2.6)]),
  ("vo1/web3-line06-C", "Under each cover, choose [Read and Listen], or open the [PDF].", [
     ("cam", 1.0, None, 0.5), ("cursor", True), ("camvis", 1.0, "Read & Listen"), ("movevis", "Read & Listen", 0.7), ("wait", 0.5), ("movevis", "PDF", 0.6)]),
  ("vo1/web3-line07-C", "And on every issue page, [Browse Full Archive] brings you back.", [
     ("goto", "/issues/2026-11/", 0.3), ("cursor", False), ("cam", 1.0, None, 0), ("scroll", "text=Browse Full Archive", 1.3, 300), ("cursor", True),
     ("cam", None, "text=Browse Full Archive", 0.8), ("move", "text=Browse Full Archive", 0.7)]),
 ]),
 dict(n=4, name="web-4-search", title="Search articles, issues and verses", lines=[
  ("vo1/web4-line01-B", "Looking for something? Press the [search icon].", [
     ("goto", "/", 0), ("cam", 1.0, None, 0), ("cam", 1.6, "a.soi-menu-ico[aria-label='Search']", 1.6),
     ("click", "a.soi-menu-ico[aria-label='Search']", 0.8, 1.0), ("cam", 1.0, None, 0)]),
  ("vo3/web4fix-line01-A", "Search covers [every article] in [all the issues].", [
     ("cursor", False), ("scroll", "input[type=search], main input[type=text]", 1.2, 330), ("cam", 1.25, "input[type=search], main input[type=text]", 1.4)]),
  ("vo1/web4-line03-B", "Type a word, like [patience]. Every match is [highlighted].", [
     ("cursor", True), ("type", "input[type=search], main input[type=text]", "patience", 10), ("press", "Enter"), ("wait", 0.8), ("shot",),
     ("cam", 1.0, None, 0.6), ("scroll", "main a:has(mark), main a:has-text('ISSUE')", 0.9, 470), ("cam", 1.3, (200, 380, 1040, 520), 0.7)]),
  ("vo1/web4-line04-B", "Narrow it down by [section] or by [year].", [
     ("cam", 1.0, None, 0.5), ("click", "button:has-text('Articles')", 0.6, 0.6), ("click", "button:has-text('2016')", 0.7, 0.6)]),
  ("vo1/web4-line05-B", "[Quran references] work too. Type [51:56] to find every article that cites the verse.", [
     ("js", "document.querySelectorAll('button').forEach(b=>{if(b.textContent.trim()==='All')b.click()})"),
     ("click", ".soi-sx-clear", 0.6, 0.3), ("type", "input[type=search], main input[type=text]", "51:56", 7), ("press", "Enter"),
     ("wait", 0.9), ("shot",), ("cam", 1.25, (200, 380, 1040, 520), 1.0)]),
  ("vo1/web4-line06-B", "Over a [thousand verses] can be found this way.", [
     ("cursor", False), ("scroll", "+500", 1.8)]),
  ("vo1/web4-line07-B", "Tap a [result], and it opens right at that article.", [
     ("cursor", True), ("cam", 1.0, None, 0.4), ("click", "text=/ISSUE \\d+ ·/i", 0.7, 2.2), ("cam", 1.0, None, 0)]),
 ]),
 dict(n=5, name="web-5-quotes", title="Quotes and Quote of the day", lines=[
  ("vo1/web5-line01-C", "[Quotes] holds [1,778 reflections] from every issue.", [
     ("goto", "/quotes/", 0), ("cursor", False), ("scroll", "button:has-text('Spotlight')", 1.6, 330), ("cam", 1.15, None, 2.0)]),
  ("vo1/web5-line02-B", "[Spotlight] shows one at a time. Use the [arrows] to move on.", [
     ("cursor", True), ("cam", None, ["button[aria-label='Listen to this quote']", "button[aria-label='Next quote']"], 0.8, 1.7), ("click", "button[aria-label='Next quote']", 0.8, 0.6), ("click", "button[aria-label='Next quote']", 0.6, 0.6)]),
  ("vo1/web5-line03-C", "[Gallery] shows them all as cards.", [
     ("cam", 1.0, None, 0.4), ("click", "button:has-text('Gallery')", 0.6, 0.6), ("cursor", False), ("scroll", "+420", 1.2)]),
  ("vo1/web5-line04-B", "Find a word, filter by [topic] or [year], or press [Surprise me].", [
     ("scroll", "button:has-text('Spotlight')", 0.8, 330), ("cursor", True),
     ("move", "input[placeholder*='Find a word']", 0.5), ("move", "button.soi-dd-btn >> nth=0", 0.5), ("move", "button.soi-dd-btn >> nth=1", 0.5),
     ("click", "button:has-text('Surprise me')", 0.5, 0.8)]),
  ("vo1/web5-line05-C", "Each quote can be [heard], shared as a [picture], sent on [WhatsApp] or [copied].", [
     ("click", "button:has-text('Spotlight')", 0.4, 0.3), ("cam", None, ["button[aria-label='Listen to this quote']", "button[aria-label='Copy']"], 0.8, 1.8), ("movevis", "Listen", 0.6), ("movevis", "Picture", 0.7), ("movevis", "WhatsApp", 0.7), ("movevis", "Copy", 0.7)]),
  ("vo1/web5-line06-C", "On Home, you'll find a [Quote of the day]. Press [Another quote] for a fresh one.", [
     ("goto", "/", 0), ("cam", 1.0, None, 0), ("cursor", False), ("scroll", ".soi-qotd-sec", 1.2, 70), ("cursor", True),
     ("cam", None, "#soi-qotd-home", 0.7), ("click", ".soi-q2-rand", 0.7, 1.0)]),
 ]),
 dict(n=6, name="web-6-quiz-gems", title="Take the quiz and earn gems", lines=[
  ("vo1/web6-line01-C", "Every issue ends with a short [quiz].", [
     ("goto", "/issues/2026-11/", 0), ("cursor", False), ("scroll", "button:has-text('Begin the quiz')", 2.0, 260)]),
  ("vo1/web6-line02-A", "Press [Begin the quiz], type your [name], and press [Let's Start].", [
     ("cursor", True), ("click", "text=Begin the quiz", 0.6, 0.8), ("cam", None, "#soi-quiz-name", 0.5, 1.5),
     ("type", "#soi-quiz-name", "Amina", 12), ("click", ".z-start", 0.6, 0.8)]),
  ("vo1/web6-line03-B", "[Ten questions], [thirty seconds] each.", [
     ("cam", 1.15, ".z-question", 0.6), ("cursor", False), ("live", 2.2, 6)]),
  ("vo1/web6-line04-B", "Choose an answer, and an [explanation] from the article follows.", [
     ("cursor", True), ("clickright", 0.6, 0), ("live", 1.2, 8), ("cam", None, ".z-feedback", 0.7, 1.3)]),
  ("vo1/web6-line05-C", "At the end, you get a [scoreboard] to share.", [
     ("cursor", False), ("quizdone",), ("wait", 1.2), ("shot", "cut"), ("cam", 1.0, None, 0), ("cam", 1.15, ".z-res-title", 1.2)]),
  ("vo1/web6-line06-B", "You also earn [gems] as you read.", [
     ("goto", "/gems/", 0), ("cam", 1.0, None, 0), ("scroll", "main h1, main h2", 1.4, 120)]),
  ("vo1/web6-line07-C", "[Ten] for finishing an article, [five] for each correct answer, and [twenty more] for seven or above.", [
     ("scroll", "text=/finish/i", 1.0, 300), ("cursor", True), ("cam", 1.2, (100, 250, 1240, 520), 0.8),
     ("movetext", "/finish/i", 0.8), ("movetext", "/correct/i", 1.3), ("movetext", "/7|seven/", 1.5)]),
  ("vo1/web6-line08-B", "These values may still change. The [leaderboard] opens with free accounts.", [
     ("cam", 1.0, None, 0.6), ("cursor", False), ("scroll", "text=/leaderboard/i", 1.3, 300), ("cam", 1.2, "text=/leaderboard/i", 1.0)]),
 ]),
 dict(n=7, name="web-7-saved", title="Save, Continue reading and Your reading", setup="progress", lines=[
  ("vo1/web7-line01-A", "Want to come back to something? Press [Save] on any article or quote.", [
     ("goto", "/issues/2026-11/", 0), ("js", "OPEN_SECOND"), ("wait", 0.9), ("shot",), ("cursor", False),
     ("scroll", ART + " .soi-act-save", 1.0, 300), ("cursor", True), ("cam", None, [ART + " .soi-act-save", ART + " .soi-act-share"], 0.7, 2.6),
     ("click", ART + " .soi-act-save", 0.7, 0), ("live", 1.0, 10)]),
  ("vo1/web7-line02-C", "Find everything under [Saved], the bookmark at the top.", [
     ("cam", 1.6, "a.soi-menu-ico[aria-label='Saved']", 0.8), ("click", "a.soi-menu-ico[aria-label='Saved']", 0.8, 1.0), ("cam", 1.0, None, 0)]),
  ("vo1/web7-line03-B", "Stopped listening halfway? [Continue reading] shows where you paused. Press [Resume] to carry on.", [
     ("cursor", False), ("scroll", "main h1, main h2", 1.0, 120), ("cursor", True), ("camtext", "/Continue reading/", 1.0),
     ("move", "main a:below(:text('Continue reading'))", 0.9)]),
  ("vo1/web7-line04-A", "On Home, [Your reading] will show your [progress] and [suggestions].", [
     ("goto", "/", 0), ("cam", 1.0, None, 0), ("cursor", False), ("scroll", "#soi-you", 1.6, 70)]),
  ("vo1/web7-line05-A", "For now, all of this is kept in [this browser].", [
     ("cam", 1.4, "#soi-you .soi-h-sub", 1.0)]),
  ("vo1/web7-line06-A", "Accounts arrive with the [Spirit of Islam app].", [
     ("cam", 1.0, None, 0.5), ("scroll", ".soi-getapp", 1.2, 110), ("cam", None, ".soi-getapp-txt h2", 0.9)]),
 ]),
 dict(n=8, name="web-8-contact", title="Contact us", lines=[
  ("vo1/web8-line01-C", "Want to write to Spirit of Islam? Open [Contact Us].", [
     ("goto", "/", 0), ("cam", 1.0, None, 0), ("cam", 1.4, NAV_LINKS, 1.4), ("click", "a:has-text('Contact Us')", 0.8, 1.2),
     ("cam", 1.0, None, 0), ("cursor", False), ("scroll", "#soi-contact", 1.0, 120)]),
  ("vo1/web8-line02-A", "Enter your [name] and [email], choose a [topic], and write your [message].", [
     ("cursor", True), ("cam", 1.2, "#soi-contact .soi-cf-step1", 0.6),
     ("type", "#soi-contact input[name=name]", "Amina", 18), ("type", "#soi-contact input[name=email]", "amina@example.com", 34),
     ("click", "#soi-contact .soi-dd-btn", 0.4, 0.3), ("click", "#soi-contact li[data-v='A question about an article']", 0.4, 0.3),
     ("type", "#soi-contact textarea", "I have a question about this issue.", 44)]),
  ("vo1/web8-line03-C", "Press [Send me a code]. A [six-digit code] arrives in your inbox.", [
     ("click", "#soi-contact button[type=submit]", 0.5, 1.0), ("cam", 1.6, "#soi-contact .soi-cf-step2", 0.8)]),
  ("vo1/web8-line04-C", "Type it in, and press [Send my message].", [
     ("type", "#soi-contact .soi-cf-code", "482913", 10), ("move", "#soi-contact [data-cf=send]", 0.6)]),
  ("vo1/web8-line05-C", "The code simply shows the message is really [from you]. It works for [fifteen minutes].", [
     ("cam", 1.6, "#soi-contact .soi-cf-sent", 0.8), ("wait", 2.2), ("cam", 1.25, "#soi-contact .soi-cf-notes p", 1.0)]),
  ("vo1/web8-line06-C", "A [reply] comes by email.", [
     ("cam", 1.6, "#soi-contact .soi-cf-step2", 0.5), ("click", "#soi-contact [data-cf=send]", 0.5, 0.8)]),
  ("vo1/web8-line07-B", "You're all set.", [
     ("cam", 1.7, "#soi-contact .soi-cf-done", 0.8)]),
 ]),
]

JS = {
 # answer the rest of the quiz quickly (not filmed): pick an option, then Next, until the scoreboard shows
 "QUIZ_FINISH": """async () => { const w = ms => new Promise(r => setTimeout(r, ms));
   const zb = () => [...document.querySelectorAll('button')].filter(b => b.offsetParent && [...b.classList].some(c => c.startsWith('z-')));
   const nextBtn = () => zb().find(b => !b.disabled && !b.classList.contains('z-opt') && (b.classList.contains('z-next') || /next|continue|result|finish|score/i.test(b.innerText)));
   const done = () => { const r = document.querySelector('.z-res-title'); return r && r.offsetParent && r.getBoundingClientRect().height > 0; };
   for (let k = 0; k < 90 && !done(); k++) {
     const n = nextBtn(); if (n) { n.click(); await w(450); continue; }
     const o = zb().find(b => b.classList.contains('z-opt') && !b.disabled); if (o) { o.click(); await w(550); continue; }
     await w(300); }
   if (done()) { document.querySelector('.z-res-title').scrollIntoView({block: 'center'}); return ''; }
   return 'quiz buttons: ' + zb().map(b => b.className + ' "' + b.innerText.trim().slice(0, 20) + '"' + (b.disabled ? ' off' : '')).join(' | '); }""",
 # index of the right answer to the question on screen (read from the quiz data in the page)
 "QUIZ_RIGHT": """() => { const s = [...document.scripts].map(x => x.textContent).find(x => x.includes('var QUESTIONS ='));
   if (!s) return -1; const i = s.indexOf('[', s.indexOf('var QUESTIONS =')); let Q = null, e = i;
   while (!Q && (e = s.indexOf('];', e + 1)) > 0) { try { Q = Function('return ' + s.slice(i, e + 1))(); } catch (x) {} }
   const qs = document.querySelector('.z-question'); if (!Q || !qs) return -1;
   const q = Q.find(x => x.q.trim() === qs.textContent.trim()); if (!q) return -1;
   const right = q.options[q.answer][0].trim();
   return [...document.querySelectorAll('.z-opt')].findIndex(b => (b.querySelector('.z-opt-text') || b).firstChild.textContent.trim() === right); }""",
 # open the second article (so Save shows "Save", not the first article the voice line 1 of video 2 used)
 "OPEN_SECOND": """() => { const t = document.querySelectorAll('.ev-item button.ev-tab')[1]; if (t) t.click(); }""",
}
