"""Builds the HTML of the SOI magazine interior (B/W). Usage: build(plan) -> html string.
plan = {'quotes': {art_id: [ (quote_index, height_mm) ]}, 'pages': {art_id: printed page no}, 'fullq': [(after_art_id, quote_index)]}"""
import json, re, html as H

ISSUE = 'Issue 134 January-February 2027'
A = json.load(open('/home/claude/mag/build/content.json'))

QUOTES = [
 ("Wisdom is to overlook other’s shortcomings and remain aware of your own.", "Maulana Wahiduddin Khan"),
 ("Someone may take away your wealth, but no one is powerful enough to take away your destiny.", "Maulana Wahiduddin Khan"),
 ("Do not become <em>imma’a</em>, that is, do not say that if people treat you well, you will treat them well, and if they harm you, you will do worse to them. You should rather get into the habit of doing good to those who are good to you, and doing no wrong to those who harm you.", "Prophet Muhammad (Sunan al-Tirmidhi 2007)"),
 ("Pampering children is the worst gift parents can give them. Conversely, training them to lead a principled life is the best gift parents can offer.", "Maulana Wahiduddin Khan"),
 ("In the face of arrogant pride, respond with calmness.", "Quran, 48: 26"),
 ("On the Day of Judgement, no step shall man stir until he has answered five questions: His life and how he spent it, his knowledge and how he used it, his wealth and how he acquired it and spent it, and his body and how he utilized it.", "Prophet Muhammad"),
 ("The best person among you is the one who is best to his family.", ""),
 ("God abhors those who indulge in shameless talk and use indecent language.", ""),
 ("The true meaning of repentance is to strive, with a new zeal, to do as many good deeds as possible. That is, forget the opportunity you lost, and use whatever opportunity remains to the maximum.", ""),
 ("Self-discipline is a master formula by which one can manage all the affairs of one’s life.", ""),
 ("The most important thing about patience is that it qualifies one for divine succour.", ""),
]
QPHOTO = ['n21','n37','n44','n30','n42','n24','n38','n43','n26','n22','n41','n38','n27']

TOC = [
 ('jubilee', '50 Years of Al-Risala'),
 ('editorial', 'From the Editorial Director’s Desk'),
 ('tribute', 'A Golden Tribute'),
 ('farida', 'Prof. Farida Khanam: Her Role in Al-Risala'),
 ('alrisala', 'Al-Risala: A Magazine, A Movement, A Mission'),
 ('purpose', 'The Question We Rarely Ask'),
 ('science', 'The Science of Life'),
 ('paradise', 'The Price of Paradise'),
 ('beststory', 'The Best Story'),
 ('god', 'God: A Source of Conviction'),
 ('destiny', 'Destiny and Free Will'),
 ('wonders', 'A World of Wonders'),
 ('interview', 'A Special Conversation'),
 ('dua', 'Dua Journal: Gift Edition'),
 ('heart', 'Guarding the Heart'),
 ('love', 'Towards Global Peace'),
 ('inner', 'Building the Inner Self'),
 ('moment', 'Seizing the Moment'),
 ('newsletter', 'CPS Newsletter'),
 ('mentor', 'Maulana Wahiduddin Khan Saheb: My Mentor'),
 ('faq', 'Your Questions Answered'),
 ('wog', 'The Word of God'),
]

NOTICE = [
 "Late Maulana Wahiduddin Khan, renowned Islamic scholar and recipient of the Padma Bhushan and Padma Vibhushan awards, on 19<sup>th</sup> May 2006 executed a Deed of Trust and the Trust was named as Centre for Peace and Spirituality International (CPS International) having its head office at 1, Nizamuddin West Market, New Delhi 110013. CPS international does not engage in any commercial activity nor does it sell any products",
 "The Objective of the trust is charity, development of human values, secular thinking, cultural harmony, education and advancement of any object of general public utility not involving any activity of profit. The objective also include non-violence and peaceful co-existence.",
 "CPS International operates solely from its head office and has no branch or branches, or affiliated organizations or is associated with any group(s) anywhere in the world.",
 "Any individual or group impersonating a CPS representative or claiming to act on behalf of CPS International without official authorization is doing so fraudulently and at its own risk.",
]

CSS = open('/home/claude/mag/build/mag.css').read()


def qsize(i):
    n = len(re.sub('<[^>]+>', '', QUOTES[i][0]))
    return n


def quote_box(i, h_mm, photo, cls='qimg'):
    t, by = QUOTES[i]
    n = qsize(i)
    fs = 17.5 if n < 80 else 15.5 if n < 120 else 13 if n < 190 else 11.6
    if h_mm < 62 and n >= 80: fs -= 1.5
    cap = f'<span class="qby">— {by}</span>' if by else ''
    return (f'<div class="{cls}" style="height:{h_mm}mm"><span class="c tl"></span><span class="c tr"></span><span class="c bl"></span><span class="c br"></span>'
            f'<div class="qph" style="background-image:url(img/{photo}.jpg)"><div class="qtx" style="font-size:{fs}pt">{t}{cap}</div></div></div>')


def para(b, first=False):
    if b['t'] == 'h':
        return f'<h3 class="nh"><img src="orn/news_icon.png" alt="">{b["h"]}</h3>'
    if b['t'] == 'ul':
        return '<ul>' + ''.join(f'<li>{linkify(x)}</li>' for x in b['items']) + '</ul>'
    if b['t'] == 'img':
        cls = 'covers' if len(b['src']) > 2 else 'pics'
        ims = ''.join(f'<img src="img/d{re.search(r"(\d+)", s).group(1)}.jpg" alt="">' for s in b['src'])
        return f'<div class="{cls}">{ims}</div>'
    h = b['h']
    if h.startswith('(~') or h.startswith('<em>(~'):
        return f'<p class="by">{h}</p>'
    c = ' class="drop"' if first else ''
    return f'<p{c}>{linkify(h)}</p>'


def linkify(h):
    def rep(m):
        u = m.group(0)
        href = u if u.startswith('http') else 'https://' + u
        return f'<a class="url" href="{href}">{u}</a>'
    return re.sub(r'(https?://[^\s<]+[^\s<.,)])|(www\.[^\s<]+[^\s<.,)])', rep, h)


def header(a):
    out = ''
    if a.get('label'):
        out += f'<div class="eyebrow">{a["label"]}</div><img class="divider" src="orn/divider.png" alt="">'
        out += f'<h2 class="t2">{a["title"]}</h2>'
    else:
        out += f'<h1 class="t">{a["title"]}</h1>'
    if a.get('sub'):
        out += f'<div class="sub">{a["sub"]}</div>'
    if not a.get('label'):
        out += '<img class="divider short" src="orn/divider.png" alt="">'
    return f'<header>{out}</header>'


def article(a, plan, photo_iter):
    aid = a['id']
    body = a['body']
    if a.get('covers'):
        body = [{'t': 'img', 'src': a['covers']}] + body
    bl = a.get('blurbs') or []
    # where blurbs go: spread through the article
    paras_idx = [k for k, b in enumerate(body) if b['t'] == 'p']
    spots = {}
    for j, t in enumerate(bl):
        pos = paras_idx[min(len(paras_idx) - 1, max(1, round(len(paras_idx) * (j + 1) / (len(bl) + 1)) - 1))]
        spots.setdefault(pos, []).append(t)
    parts = []
    first = True
    last_p = max(paras_idx) if paras_idx else -1
    nh = 0
    for k, b in enumerate(body):
        if aid == 'newsletter' and b['t'] == 'h':
            if nh: parts.append('<img class="nmid" src="orn/news_mid.png" alt="">')
            nh += 1
        for t in spots.get(k, []):
            parts.append(f'<aside class="blurb"><span class="c tl"></span><span class="c tr"></span><span class="c bl"></span><span class="c br"></span>{t}</aside>')
        s = para(b, first and b['t'] == 'p' and aid not in ('newsletter', 'faq', 'wog', 'interview'))
        if b['t'] == 'p':
            first = False
        if k == last_p and aid != 'newsletter':
            s = s[:-4] + ' <span class="end">&#10065;</span></p>' if s.endswith('</p>') and 'class="by"' not in s else s
        parts.append(s)
    tail = f'<div class="tail" id="tail-{aid}"></div>'
    extra = ''
    for (qi, h) in plan.get('quotes', {}).get(aid, []):
        extra += '<img class="flourish" src="orn/flourish.png" alt="">' + quote_box(qi, h, next(photo_iter))
    if not extra and aid not in ('newsletter',):
        extra = '<img class="flourish" src="orn/flourish.png" alt="">' if plan.get('flourish', {}).get(aid, True) else ''
    cls = 'art news' if aid == 'newsletter' else 'art'
    if aid in plan.get('flow', ()):
        cls += ' flow'
    hdr = header(a) if aid != 'newsletter' else '<header class="nwh"><h1 class="t">CPS Newsletter</h1><div class="note">(Note: Kindly open the magazine in a PDF reader for the links to be clickable.)</div></header>'
    mark = '<div class="tail" id="news-start"></div>' if aid == 'newsletter' else ''
    endmark = '<div class="tail" id="news-end"></div>' if aid == 'newsletter' else ''
    hdr = hdr.replace('<header', f'<header id="{aid}"', 1)
    return f'<section class="{cls}">{mark}{hdr}<div class="body">{"".join(parts)}</div>{endmark}{tail}{extra}</section>'


def front(plan):
    pages = plan.get('pages', {})
    notice = ''.join(f'<p>{p}</p>' for p in NOTICE)
    s = f'''<section class="full notice"><img class="bg" src="orn/notice_bg.png" alt=""><h1>PUBLIC NOTICE</h1><div class="ntext">{notice}</div></section>
<section class="full mast"><img class="bg" src="orn/mast_bg.png" alt="">
 <div class="logo"><img class="pg" src="img/Peogen-logo_dark.png" alt=""><img class="wm" src="img/logo_dark.png" alt=""></div>
 <img class="slogan" src="img/Slogan-Line_dark.png" alt="">
 <div class="issue">ISSUE 134 JANUARY - FEBRUARY 2027</div>
 <div class="team">
  <div><b>EDITOR-IN-CHIEF</b><span>PROF. FARIDA KHANAM</span></div><div><b>PUBLISHER</b><span>FATHIMA SARAH</span></div>
  <div><b>EDITORIAL DIRECTOR</b><span>DR. NAGHMA SIDDIQI</span></div><div><b>OFFICE</b><span>SPIRIT OF ISLAM Bengaluru<br>Karnataka, INDIA</span></div>
  <div><b>ADVISORS</b><span>INAYATHULLAH UMRI<br>PROF. ZAHEERUDDIN</span></div><div><b>ACCESS ONLINE AT</b><span><a href="https://www.spiritofislam.co.in">www.spiritofislam.co.in</a></span></div>
  <div><b>SENIOR EDITOR</b><span>MOHAMMAD USMAN</span></div><div><b>DEPUTY EDITOR</b><span>SUBIA KAUSER</span></div>
 </div></section>
<section class="full toc"><h1>CONTENTS</h1><div class="hint">(Click on a topic to read the corresponding article.)</div><ol>'''
    for aid, t in TOC:
        n = pages.get(aid)
        pn = f'{n:02d}' if n else '00'
        s += f'<li><a href="#{aid}"><span class="pl">&#10010;</span><span class="tt">{H.escape(t)}</span><span class="pn">{pn}</span></a></li>'
    s += '</ol></section>'
    j = A[0]
    s += f'''<section class="full jub" id="jubilee"><img class="bg" src="orn/mast_bg.png" alt="">
 <div class="jin"><div class="fifty">50</div><div class="yrs">YEARS OF <em>AL-RISALA</em></div><div class="urdu">(Urdu)</div>
 <div class="span">1976 &nbsp;&#9670;&nbsp; 2026</div>
 <img class="divider" src="orn/divider.png" alt="">
 {''.join('<p>'+b['h']+'</p>' for b in j['body'])}
 <img class="fl" src="orn/flourish.png" alt=""></div></section>'''
    return s


def build(plan):
    photos = iter(plan.get('photos', QPHOTO) * 3)
    parts = [front(plan)]
    fullq = {}
    for after, qi in plan.get('fullq', []):
        fullq.setdefault(after, []).append(qi)
    for a in A[1:]:
        parts.append(article(a, plan, photos))
        if a['id'] == plan.get('ad_after'):
            parts.append('<section class="adpage"><img src="img/app_ad.png" alt=""></section>')
        for qi in fullq.get(a['id'], []):
            parts.append(f'<section class="qpage">{quote_box(qi, 176, next(photos))}</section>')
    ids = [f'tail-{a["id"]}' for a in A[1:]] + ['news-start', 'news-end']
    parts.append('<div class="idx">' + ''.join(f'<a href="#{i}">.</a>' for i in ids) + '</div>')
    return f'''<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Spirit of Islam {ISSUE}</title><style>{CSS}</style></head>
<body>{"".join(parts)}</body></html>'''
