"""SOI magazine interior, v3 — follows the Nov–Dec 2026 InDesign file. build(plan, mode) -> html"""
import json, re, html as H, os
import parts3 as P

W = '/home/claude/mag/build/'
A = json.load(open(W + 'content.json'))
for a in A:
    for k in ('title', 'sub'):
        if a.get(k):
            a[k] = re.sub(r'\s+', ' ', a[k]).strip()

LABELS = {'purpose': ['JOURNEY', 'TOWARDS', 'GOD-REALIZATION'], 'science': ['PERSONAL', 'EXPERIENCES']}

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
EXTRA = json.load(open(W + 'extra_quotes.json'))
ALLQ = QUOTES + [tuple(x[:2]) for x in EXTRA]
QPHOTO = ['n21', 'n37', 'n44', 'n30', 'n42', 'n24', 'n38', 'n43', 'n26', 'n22', 'n41', 'n27', 'n17', 'n25', 'n20', 'n36']
QSTYLE = 'RKO'

TOC = [('jubilee', '50 Years of Al-Risala'), ('editorial', 'From the Editorial Director’s Desk'), ('tribute', 'A Golden Tribute'),
 ('farida', 'Prof Farida Khanam'), ('alrisala', 'Al-Risala'), ('purpose', 'The Question We Rarely Ask'), ('science', 'The Science of Life'),
 ('paradise', 'The Price of Paradise'), ('beststory', 'The Best Story'), ('god', 'God - A Source of Conviction'), ('destiny', 'Destiny and Free Will'),
 ('wonders', 'A World of Wonders'), ('interview', 'A Special Conversation'), ('dua', 'Dua Journal - Gift Edition'), ('heart', 'Guarding the Heart'),
 ('love', 'Towards Global Peace'), ('inner', 'Building the Inner Self'), ('moment', 'Seizing the Moment'), ('newsletter', 'CPS Newsletter'),
 ('mentor', 'Maulana Wahiduddin Khan Saheb'), ('faq', 'Your Questions Answered'), ('wog', 'The Word of God')]

# standard openings used in every issue (from the Nov–Dec 2026 magazine)
PEACE_INTRO = "We often talk of peace in the context of war. But this is a very narrow and restricted notion of peace. Peace is deeply linked with the entirety of human life. Peace is a complete ideology in itself. Peace is the only religion for both—man and the universe. It is the master-key that opens the doors to every success. Peace creates a favourable atmosphere for success in every endeavour. Without peace, no positive action—small or big—is possible."
FAQ_LEAD = "The remedy for ignorance is asking questions. <span class='nb'>(Prophet Muhammad)</span>"
FAQ_INTRO = "The spirit of enquiry is the hallmark of an open society and the above saying of the Prophet aptly illustrates this principle. A culture of curiosity and open-mindedness will foster development in any society by motivating its members to learn enthusiastically and enrich their knowledge. This is because awareness of one’s ignorance is half of knowledge, as it becomes a stepping-stone to seeking and finding answers. A questioning mind is like a flowing river that is replenished with fresh thoughts and ideas and continues on its journey."
WOG_INTRO = "The Quran is the book of God. It has been preserved in its entirety since its revelation to the Prophet of Islam between CE 610 and 632. It is a book that brings glad tidings to humankind, along with divine admonition, and stresses the importance of man’s discovery of the Truth on a spiritual and intellectual level."

NEWS_ICON = {'Telugu Quran': 'globe', 'Unfold': 'globe'}


def lucide(name, cls='ic'):
    s = open(f'/tmp/luc/package/icons/{name}.svg').read()
    s = re.sub(r'<!--.*?-->', '', s, flags=re.S)
    s = re.sub(r'<svg[^>]*>', f'<svg class="{cls}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">', s, 1)
    return s.strip()


def brand(name):
    d = re.search(r'd="([^"]+)"', open(f'/tmp/si/package/icons/{name}.svg').read()).group(1)
    return f'<svg class="ic" viewBox="0 0 24 24"><path d="{d}" fill="currentColor"/></svg>'


ITAL = ['Al-Risala', 'Spirit of Islam', 'Dua Journal', 'Ustaad ka maar phool ka haar', 'Speaking Tree', 'Spiritual Message', 'Tazkirul Quran']


def italicize(h):
    ps = re.split(r'(<em>.*?</em>|<a [^>]*>.*?</a>)', h)
    for i, p in enumerate(ps):
        if p.startswith(('<em>', '<a ')):
            continue
        for t in ITAL:
            p = re.sub(r'(?<![\w>])' + re.escape(t) + r'(?![\w<])', f'<em>{t}</em>', p)
        ps[i] = p
    return ''.join(ps)


URL = r'(https?://[^\s<]+[^\s<.,)])|(www\.[^\s<]+[^\s<.,)])'


def linkify(h):
    def rep(m):
        u = m.group(0)
        href = u if u.startswith('http') else 'https://' + u
        return f'<a class="url" href="{href}">{u}</a>'
    return re.sub(URL, rep, h)


PLAT = {'youtu': ('YouTube', 'youtube'), 'facebook': ('Facebook', 'facebook'), 'instagram': ('Instagram', 'instagram')}


def plat(url):
    for k, v in PLAT.items():
        if k in url: return v
    return None


def href(u):
    return u if u.startswith('http') else 'https://' + u


def link_single(label, url):
    """'Read the full report:' style (Jul–Aug 2026): label, cursor icon + address, Click Here button."""
    lab = f'<div class="nlab">{label}</div>' if label else ''
    return (f'<div class="nlink1">{lab}<div class="nurl">{lucide("mouse-pointer-click")}<a href="{href(url)}">{url}</a></div>'
            f'<a class="pill" href="{href(url)}">Click Here</a></div>')


def link_group(title, urls):
    """'YouTube links of the programme' style (May–Jun 2026): boxed title, numbered diamonds, video icon, Click Here."""
    rows = ''
    for i, u in enumerate(urls, 1):
        name, ic = plat(u) or ('the website', None)
        rows += (f'<div class="nrow"><span class="num"><b>{i:02d}</b></span>{lucide("video")}<span class="wat">Watch on {name}:</span>'
                 f'<a class="pill" href="{href(u)}">Click Here</a></div>')
    return f'<div class="ngroup"><div class="ngt">{brand("youtube")}<span>{title}</span></div>{rows}</div>'


def credit(name):
    """Author / reporter credit (as 'Report by … , CPS USA' with the microphone icon)."""
    return f'<p class="credit">{lucide("mic-vocal")}<span>{name}</span></p>'


NPH = ''.join(f'<i class="k {p}"></i>' for p in ('tl', 'tr', 'bl', 'br'))


def para(b, aid, img, first=False):
    if b['t'] == 'h':
        return f'<h3 class="nh"><img class="nb12" src="v3assets/news_bullet_Asset_12.svg" alt=""><span>{b["h"]}</span></h3>'
    if b['t'] == 'ul':
        if aid == 'newsletter':
            urls = [m.group(0) for x in b['items'] for m in [re.search(URL, re.sub('<[^>]+>', '', x))] if m]
            return link_group('Links of the programme:', urls)
        return '<ul>' + ''.join(f'<li>{linkify(italicize(x))}</li>' for x in b['items']) + '</ul>'
    if b['t'] == 'img':
        n = [re.search(r"(\d+)", s).group(1) for s in b['src']]
        if aid == 'newsletter':
            return ''.join(f'<figure class="nph">{NPH}<img src="{img}d{k}.jpg" alt=""></figure>' for k in n)
        cls = 'covers' if len(n) > 2 else 'pics'
        return f'<div class="{cls}">' + ''.join(f'<img src="{img}d{k}.jpg" alt="">' for k in n) + '</div>'
    h = b['h']
    if h.startswith('(~') or h.startswith('<em>(~'):
        return credit(re.sub(r'^(<em>)?\(~\s*|\)(</em>)?$', '', h))
    if aid == 'newsletter':
        txt = re.sub('<[^>]+>', '', h).strip()
        m = re.search(URL, txt)
        if m:
            return link_single(txt[:m.start()].strip(), m.group(0))
        if re.fullmatch(r'(Watch the programme|Watch the interview):?', txt):
            return ''
        mc = re.search(r'\s+[—–-]\s*([A-Z][\w .]+)$', h)
        if mc:
            return f'<p>{italicize(h[:mc.start()])}</p>' + credit('~ ' + mc.group(1))
    h = italicize(h)
    cls = []
    if first: cls.append('drop')
    if aid in ('interview', 'faq') and re.fullmatch(r'\s*<strong>.*</strong>\s*', h, re.S):
        cls.append('qq')
    if aid == 'wog' and re.fullmatch(r'\s*<strong>.*</strong>\s*', h, re.S):
        cls.append('verse')
    c = f' class="{" ".join(cls)}"' if cls else ''
    return f'<p{c}>{linkify(h)}</p>'


def header(a):
    aid, t, sub = a['id'], a['title'], a.get('sub', '')
    if aid == 'editorial':
        return (f'<header id="{aid}" class="ed"><h1 class="t0">{a["label"]}</h1><img class="ornd" src="v3assets/orn_divider.svg" alt="">'
                f'<h2 class="t">{t}</h2><div class="sub">{sub}</div>{P.divider()}</header>')
    if aid in LABELS:
        return f'<header id="{aid}" class="hl">{P.label(LABELS[aid])}<h1 class="tb">{t}</h1></header>{P.divider()}'
    if aid == 'love':
        return (f'<header id="{aid}" class="gp"><h1 class="tk">TOWARDS GLOBAL PEACE</h1>{P.divider("#464276")}'
                f'<div class="gpi"><p>{PEACE_INTRO}</p><img class="dove" src="v3assets/dove.svg" alt=""></div><img class="ornd" src="v3assets/orn_divider_black.svg" alt="">'
                f'<h2 class="t">The Power of Love</h2></header>')
    if aid == 'newsletter':
        return (f'<header id="{aid}" class="nwh"><h1>CPS NEWSLETTER</h1>'
                f'<div class="note"><img class="notebg" src="v3assets/news_note.svg" alt=""><span>Note: Kindly open the magazine in a PDF reader for the links to be clickable</span></div></header>')
    if aid == 'faq':
        return (f'<header id="{aid}" class="faqh"><div class="fq"><img class="chat" src="v3assets/chat_l.svg" alt=""><h1 class="t">YOUR QUESTIONS ANSWERED</h1><img class="chat" src="v3assets/chat_r.svg" alt=""></div>'
                f'{P.divider("#1d1d1b")}<p class="lead">{FAQ_LEAD}</p><p class="intro">{FAQ_INTRO}</p><img class="ornd" src="v3assets/orn_divider.svg" alt=""></header>')
    if aid == 'wog':
        return (f'<header id="{aid}"><h1 class="t">THE WORD OF GOD</h1><div class="sub">From The Scriptures</div>{P.divider()}'
                f'<div class="wogi"><div><p class="intro">{WOG_INTRO}</p><p class="tr">Translated from Arabic and commentary by<br><b>Maulana Wahiduddin Khan</b></p></div><img src="v3assets/quran.png" alt=""></div>'
                f'<img class="ornd" src="v3assets/orn_divider.svg" alt=""><div class="bism">In the name of God, the Most Gracious, the Most Merciful</div></header>')
    return f'<header id="{aid}"><h1 class="t">{t}</h1>' + (f'<div class="sub">{sub}</div>' if sub else '') + f'{P.divider()}</header>'


def article(a, plan, ctx):
    aid = a['id']
    body = list(a['body'])
    if a.get('covers'):
        body = [{'t': 'img', 'src': a['covers']}] + body
    bl = a.get('blurbs') or []
    pidx = [k for k, b in enumerate(body) if b['t'] == 'p']
    spots = {}
    for j, t in enumerate(bl):
        pos = pidx[min(len(pidx) - 1, max(1, round(len(pidx) * (j + 1) / (len(bl) + 1)) - 1))]
        spots.setdefault(pos, []).append(t)
    if aid == 'newsletter':
        nb, pend = [], None
        for b in body:
            if b['t'] == 'img':
                # put the photo after the first paragraph of the same item
                j = len(nb) - 1
                while j > 0 and nb[j]['t'] != 'h': j -= 1
                nb.insert(min(len(nb), j + 2), b)
            else:
                nb.append(b)
        body = nb
    out, first, nh = [], True, 0
    last_any = max([k for k, b in enumerate(body) if b['t'] in ('p', 'ul')] or [-1])
    for k, b in enumerate(body):
        if aid == 'newsletter' and b['t'] == 'h':
            if nh: out.append('<div class="nsep">' + '<img class="n11" src="v3assets/news_divider_Asset_11.svg" alt="">' + '</div>')
            nh += 1
        mq = plan.get('midq', {}).get(aid)
        if mq and k == pidx[max(1, int(len(pidx) * 0.55))]:
            q, by = ALLQ[mq[0]]
            st = QSTYLE[ctx['qn'] % len(QSTYLE)]
            out.append('<div class="midq">' + P.quote_box(q, by, mq[1], ctx['img'] + QPHOTO[ctx['qn'] % len(QPHOTO)] + '.jpg', st, f'm{aid}{ctx["qn"]}') + '</div>')
            ctx['qn'] += 1
        for t in spots.get(k, []):
            side = 'L' if ctx['bl'] % 2 == 0 else 'R'
            ctx['bl'] += 1
            out.append(f'<aside class="blurb b{side}">{P.blurb_frame()}<div>{t}</div></aside>')
        s = para(b, aid, ctx['img'], first and b['t'] == 'p' and aid not in ('newsletter', 'faq', 'wog', 'interview'))
        if b['t'] == 'p': first = False
        if k == last_any and aid != 'newsletter':
            if s.endswith('</p>') and 'class="credit"' not in s:
                s = s[:-4] + f' <span class="end">&#10065;</span><a class="tail" id="tail-{aid}"></a></p>'
            elif s.endswith('</li></ul>'):
                s = s[:-10] + f' <span class="end">&#10065;</span><a class="tail" id="tail-{aid}"></a></li></ul>'
            else:
                s = s + f'<div class="tail" id="tail-{aid}"></div>'
        out.append(s)
    extra = ''
    for (qi, h) in plan.get('quotes', {}).get(aid, []):
        q, by = ALLQ[qi]
        st = QSTYLE[ctx['qn'] % len(QSTYLE)]
        extra += f'<img class="flourish" src="{ctx["fl"]}" alt="">' + P.quote_box(q, by, h, ctx['img'] + QPHOTO[ctx['qn'] % len(QPHOTO)] + '.jpg', st, f'{aid}{ctx["qn"]}')
        extra += f'<div class="tail" id="qend-{aid}"></div>'
        ctx['qn'] += 1
    if not extra and aid not in ('newsletter',):
        extra = f'<img class="flourish" src="{ctx["fl"]}" alt="">'
    cls = 'art news' if aid == 'newsletter' else f'art a-{aid}'
    if aid in plan.get('tight', ()): cls += ' tight'
    if aid in plan.get('tighter', ()): cls += ' tighter'
    if aid in plan.get('nofl', ()): extra = ''
    mark = '<div class="tail" id="news-start"></div>' if aid == 'newsletter' else ''
    end = '<div class="tail" id="news-end"></div>' if aid == 'newsletter' else ''
    return f'<section class="{cls}">{mark}{header(a)}<div class="body">{"".join(out)}{'' if f'tail-{aid}' in ''.join(out) else f'<div class="tail" id="tail-{aid}"></div>'}</div>{end}{extra}</section>'


def placeholder(name):
    """An empty full page; compose() puts the page from the previous issue's file here."""
    return f'<section class="full ph" id="ph-{name}"></section>'


def contents(plan):
    pages = plan.get('pages', {})
    rows = ''
    for aid, t in TOC:
        n = pages.get(aid)
        rows += f'<li><a href="#{aid}"><span class="pl"><img class="plus" src="v3assets/toc_plus.svg" alt=""></span><span class="tt">{H.escape(t.upper())}</span><span class="pn">{(f"{n:02d}" if n else "00")}</span></a></li>'
    return (f'<section class="full toc" id="contents"><h1>CONTENTs</h1><img class="tocorn" src="v3assets/toc_orn.svg" alt="">'
            f'<div class="hint">(Click on a topic to read the corresponding article.)</div><ol>{rows}</ol></section>')


STAR = ('<pattern id="star" width="24" height="24" patternUnits="userSpaceOnUse"><g fill="none" stroke="#d9cfb8" stroke-width=".6">'
        '<rect x="6" y="6" width="12" height="12"/><rect x="6" y="6" width="12" height="12" transform="rotate(45 12 12)"/></g></pattern>')


def jubilee(mode):
    j = A[0]
    img = 'img/col/' if mode == 'col' else 'img/'
    paras = ''.join('<p>' + b['h'] + '</p>' for b in j['body'])
    return f'''<section class="full jub" id="jubilee">
<svg class="pat" viewBox="0 0 148 210" preserveAspectRatio="xMidYMid slice"><defs>{STAR}</defs><rect width="148" height="210" fill="url(#star)"/></svg>
<div class="jframe"><div class="jin">
 <div class="kick">Celebrating</div>
 <div class="fifty">50</div>
 <div class="yrs">YEARS OF <em>AL-RISALA</em></div>
 <div class="ribbon"><span>1976</span><img class="d9 short" src="v3assets/divider_Asset_9.svg" alt=""><span>2026</span></div>
 {paras}
 <div class="covs"><figure><img src="{img}d2.jpg" alt=""><figcaption>The first issue · 1976</figcaption></figure><figure><img src="{img}d5.jpg" alt=""><figcaption>English edition · 1984</figcaption></figure><figure><img src="{img}d7.jpg" alt=""><figcaption>Today · 2025</figcaption></figure></div>
 <img class="ornd" src="v3assets/orn_divider.svg" alt="">
</div></div></section>'''


def build(plan, mode='col'):
    ctx = {'qn': 0, 'bl': 0, 'img': 'img/col/' if mode == 'col' else 'img/', 'fl': 'v3assets/flourish_dt.png' if mode == 'col' else 'orn/flourish.png'}
    out = [placeholder('notice'), placeholder('mast'), contents(plan), jubilee(mode)]
    for a in A[1:]:
        if a['id'] == 'purpose':
            out.append(placeholder('infocus'))
        out.append(article(a, plan, ctx))
        for qi in []:
            q, by = ALLQ[qi]
            st = QSTYLE[ctx['qn'] % len(QSTYLE)]
            out.append('<section class="qpage">' + P.quote_box(q, by, 495, ctx['img'] + QPHOTO[ctx['qn'] % len(QPHOTO)] + '.jpg', st, f'fq{ctx["qn"]}') + '</section>')
            ctx['qn'] += 1
    ids = [f'tail-{a["id"]}' for a in A[1:]] + ['news-start', 'news-end', 'ph-notice', 'ph-mast', 'ph-infocus', 'contents', 'jubilee'] + [f'qend-{k}' for k in plan.get('quotes', {})]
    out.append('<div class="idx">' + ''.join(f'<a href="#{i}">.</a>' for i in ids) + '</div>')
    css = open(W + 'mag3.css').read()
    return f'''<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Spirit of Islam</title><style>{css}</style></head>
<body class="{mode}">{"".join(out)}</body></html>'''
