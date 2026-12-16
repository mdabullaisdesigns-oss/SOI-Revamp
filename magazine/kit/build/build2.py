"""SOI magazine interior, v2 (colour + B/W). build(plan, mode) -> html"""
import json, re, html as H, os
import parts

W = '/home/claude/mag/build/'
ISSUE = 'Issue 134 January-February 2027'
A = json.load(open(W + 'content.json'))
for a in A:
    for k in ('title', 'sub'):
        if a.get(k):
            a[k] = re.sub(r'\s+', ' ', a[k]).strip()

LABELS = {'purpose': 'Journey towards<br>God-realization', 'science': 'Personal<br>Experiences', 'love': 'Towards<br>Global Peace'}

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
# extra quotes taken from this issue's own text (used only to fill space)
EXTRA = json.load(open(W + 'extra_quotes.json')) if os.path.exists(W + 'extra_quotes.json') else []
ALLQ = QUOTES + [tuple(x[:2]) for x in EXTRA]
QPHOTO = ['n21', 'n37', 'n44', 'n30', 'n42', 'n24', 'n38', 'n43', 'n26', 'n22', 'n41', 'n27', 'n17', 'n25']

TOC = [('jubilee', '50 Years of Al-Risala'), ('editorial', 'From the Editorial Director’s Desk'), ('tribute', 'A Golden Tribute'),
 ('farida', 'Prof. Farida Khanam: Her Role in Al-Risala'), ('alrisala', 'Al-Risala: A Magazine, A Movement, A Mission'), ('infocus', 'In Focus'),
 ('purpose', 'The Question We Rarely Ask'), ('science', 'The Science of Life'), ('paradise', 'The Price of Paradise'), ('beststory', 'The Best Story'),
 ('god', 'God: A Source of Conviction'), ('destiny', 'Destiny and Free Will'), ('wonders', 'A World of Wonders'), ('interview', 'A Special Conversation'),
 ('dua', 'Dua Journal: Gift Edition'), ('heart', 'Guarding the Heart'), ('love', 'Towards Global Peace'), ('inner', 'Building the Inner Self'),
 ('moment', 'Seizing the Moment'), ('newsletter', 'CPS Newsletter'), ('mentor', 'Maulana Wahiduddin Khan Saheb: My Mentor'),
 ('faq', 'Your Questions Answered'), ('wog', 'The Word of God')]

NOTICE = [
 "Late Maulana Wahiduddin Khan, renowned Islamic scholar and recipient of the Padma Bhushan and Padma Vibhushan awards, on 19<sup>th</sup> May 2006 executed a Deed of Trust and the Trust was named as Centre for Peace and Spirituality International (CPS International) having its head office at 1, Nizamuddin West Market, New Delhi 110013. CPS international does not engage in any commercial activity nor does it sell any products",
 "The Objective of the trust is charity, development of human values, secular thinking, cultural harmony, education and advancement of any object of general public utility not involving any activity of profit. The objective also include non-violence and peaceful co-existence.",
 "CPS International operates solely from its head office and has no branch or branches, or affiliated organizations or is associated with any group(s) anywhere in the world.",
 "Any individual or group impersonating a CPS representative or claiming to act on behalf of CPS International without official authorization is doing so fraudulently and at its own risk.",
]
INFOCUS = [
 "We bring you two articles every issue under the headings of ‘Personal Experiences’ and ‘Journey towards God-realization’ of our mentor Maulana Wahiduddin Khan (1925-2021). Though he is no more with us, we feel the presence of his guiding spirit motivating us through his teachings and his advice.",
 "Maulana, through his study of science, religion, psychology and the experiences of his own life, enlightens about the path to discovery of God through one’s journey of life. A discovery of this kind involves pondering on the Word of God, converting one’s material experiences into spiritual insights, constant introspection, and contemplating on the numerous phenomena of the universe.",
 "The journey of realization begins with a questing spirit. Seeking is an intellectual journey. If a person is sincere and honest in his discovery of God, if there is no negativity in his thinking, if he is free from prejudices, if he has become a completely complex-free soul, attainment of God-realization is as certain as the dawn of light after the rising of the sun.",
]
INFOCUS_Q = ("The greatest success in this world is to live life in such a manner that you should not have an iota of negative thought against any person. You should depart from this world with a totally positive mindset. This is my last discovery in this world.", "Maulana Wahiduddin Khan (1925-2021)")

# newsletter icons (Lucide, ISC licence) and social marks (Simple Icons, CC0)
NEWS_ICON = {'Roman Urdu': 'book-open-text', 'Telugu Quran': 'globe', 'CPS USA': 'plane', 'Interfaith Assembly': 'handshake',
             'Recognition': 'award', 'Wedding': 'gift', 'Youth Session': 'lightbulb', 'Vidyajyoti': 'school',
             'Newspaper': 'newspaper', 'Unfold': 'sparkles'}


def lucide(name, cls='ic'):
    s = open(f'/tmp/luc/package/icons/{name}.svg').read()
    s = re.sub(r'<!--.*?-->', '', s, flags=re.S)
    s = re.sub(r'<svg[^>]*>', f'<svg class="{cls}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round">', s, 1)
    return s.strip()


def brand(name):
    s = open(f'/tmp/si/package/icons/{name}.svg').read()
    d = re.search(r'd="([^"]+)"', s).group(1)
    return f'<svg class="si" viewBox="0 0 24 24"><path d="{d}" fill="currentColor"/></svg>'


ITAL = ['Al-Risala', 'Spirit of Islam', 'Dua Journal', 'Ustaad ka maar phool ka haar', 'Speaking Tree', 'Spiritual Message', 'Tazkirul Quran']


def italicize(h):
    # wrap known titles/terms in <em> when they are not already inside <em>…</em> or a link/heading
    parts_ = re.split(r'(<em>.*?</em>|<a [^>]*>.*?</a>)', h)
    for i, p in enumerate(parts_):
        if p.startswith('<em>') or p.startswith('<a '):
            continue
        for t in ITAL:
            p = re.sub(r'(?<![\w>])' + re.escape(t) + r'(?![\w<])', f'<em>{t}</em>', p)
        parts_[i] = p
    return ''.join(parts_)


def linkify(h):
    def rep(m):
        u = m.group(0)
        href = u if u.startswith('http') else 'https://' + u
        ic = ''
        if 'youtu' in u: ic = brand('youtube')
        elif 'facebook' in u: ic = brand('facebook')
        elif 'instagram' in u: ic = brand('instagram')
        else: ic = lucide('globe', 'ic sm')
        return f'<a class="url" href="{href}">{ic}<span>{u}</span></a>'
    return re.sub(r'(https?://[^\s<]+[^\s<.,)])|(www\.[^\s<]+[^\s<.,)])', rep, h)


def para(b, aid, first=False):
    if b['t'] == 'h':
        ic = 'megaphone'
        for k, v in NEWS_ICON.items():
            if k.lower() in b['h'].lower(): ic = v
        return f'<h3 class="nh"><span class="nhi">{lucide(ic)}</span><span>{b["h"]}</span></h3>'
    if b['t'] == 'ul':
        return '<ul>' + ''.join(f'<li>{linkify(italicize(x))}</li>' for x in b['items']) + '</ul>'
    if b['t'] == 'img':
        cls = 'covers' if len(b['src']) > 2 else 'pics'
        ims = ''.join(f'<img src="{{IMG}}d{re.search(r"(\d+)", s).group(1)}.jpg" alt="">' for s in b['src'])
        return f'<div class="{cls}">{ims}</div>'
    h = b['h']
    if h.startswith('(~') or h.startswith('<em>(~'):
        return f'<p class="by">{h}</p>'
    h = italicize(h)
    cls = []
    if first: cls.append('drop')
    if aid in ('interview', 'faq') and re.fullmatch(r'\s*<strong>.*</strong>\s*', h, re.S):
        cls.append('qq')
    c = f' class="{" ".join(cls)}"' if cls else ''
    return f'<p{c}>{linkify(h)}</p>'


def header(a):
    aid = a['id']
    t, sub = a['title'], a.get('sub', '')
    if aid == 'editorial':
        return (f'<header id="{aid}"><h1 class="t">{a["label"]}</h1>{parts.divider()}'
                f'<h2 class="t2">{t}</h2><div class="sub">{sub}</div></header>')
    if aid in LABELS:
        if aid == 'love':
            t, sub = 'The Power of Love', ''
        return (f'<header id="{aid}" class="hl">{parts.label_box(LABELS[aid])}<div class="ht"><h1 class="t">{t}</h1>'
                + (f'<div class="sub">{sub}</div>' if sub else '') + f'</div></header>{parts.divider()}')
    if aid == 'newsletter':
        return (f'<header id="{aid}"><h1 class="t">CPS Newsletter</h1>{parts.divider()}'
                '<div class="note">Kindly open the magazine in a PDF reader for the links to be clickable.</div></header>')
    return f'<header id="{aid}"><h1 class="t">{t}</h1>' + (f'<div class="sub">{sub}</div>' if sub else '') + f'{parts.divider()}</header>'


QW = 119.6   # quote box width (mm)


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
    out, first, nh = [], True, 0
    last_any = max([k for k, b in enumerate(body) if b['t'] in ('p', 'ul')] or [-1])
    last_p = max(pidx) if pidx else -1
    for k, b in enumerate(body):
        if aid == 'newsletter' and b['t'] == 'h':
            if nh: out.append('<div class="nsep">' + parts.divider() + '</div>')
            nh += 1
        for t in spots.get(k, []):
            out.append(f'<aside class="blurb">{parts.ornament_frame()}<div>{t}</div></aside>')
        s = para(b, aid, first and b['t'] == 'p' and aid not in ('newsletter', 'faq', 'wog', 'interview'))
        if b['t'] == 'p': first = False
        if k == last_p and k == last_any and aid != 'newsletter' and s.endswith('</p>') and 'class="by"' not in s:
            s = s[:-4] + ' <span class="end">&#10065;</span></p>'
        if k == last_any and b['t'] == 'ul' and aid != 'newsletter':
            s = s[:-10] + ' <span class="end">&#10065;</span></li></ul>'
        out.append(s)
    extra = ''
    for (qi, h) in plan.get('quotes', {}).get(aid, []):
        st = 'ABCDE'[ctx['qn'] % 5]
        q, by = ALLQ[qi]
        extra += '<img class="flourish" src="orn/flourish.png" alt="">' + parts.quote_box(q, by, QW, h, ctx['img'] + QPHOTO[ctx['qn'] % len(QPHOTO)] + '.jpg', st, f'{aid}{ctx["qn"]}')
        ctx['qn'] += 1
        extra += f'<div class="tail" id="qend-{aid}"></div>'
    if not extra and aid != 'newsletter':
        extra = '<img class="flourish" src="orn/flourish.png" alt="">'
    cls = 'art news' if aid == 'newsletter' else 'art'
    mark = '<div class="tail" id="news-start"></div>' if aid == 'newsletter' else ''
    end = '<div class="tail" id="news-end"></div>' if aid == 'newsletter' else ''
    return (f'<section class="{cls} a-{aid}">{mark}{header(a)}<div class="body">{"".join(out)}</div>{end}'
            f'<div class="tail" id="tail-{aid}"></div>{extra}</section>')


def front(plan, mode):
    pages = plan.get('pages', {})
    ink = 'teal' if mode == 'col' else 'dark'
    notice = ''.join(f'<p>{p}</p>' for p in NOTICE)
    s = f'''<section class="full notice"><img class="bg" src="vec/notice_{mode}.svg" alt=""><h1>PUBLIC NOTICE</h1><div class="ntext">{notice}</div></section>
<section class="full mast"><img class="bg" src="vec/mast_{mode}.svg" alt="">
 <div class="logo"><img class="pg" src="img/Peogen-logo_{ink}.png" alt=""><img class="wm" src="img/logo_{ink}.png" alt=""></div>
 <img class="slogan" src="img/Slogan-Line_{ink}.png" alt="">
 <div class="issue">ISSUE 134 &nbsp;·&nbsp; JANUARY - FEBRUARY 2027</div>
 <div class="team">
  <div><b>EDITOR-IN-CHIEF</b><span>PROF. FARIDA KHANAM</span></div><div><b>PUBLISHER</b><span>FATHIMA SARAH</span></div>
  <div><b>EDITORIAL DIRECTOR</b><span>DR. NAGHMA SIDDIQI</span></div><div><b>OFFICE</b><span>SPIRIT OF ISLAM Bengaluru<br>Karnataka, INDIA</span></div>
  <div><b>ADVISORS</b><span>INAYATHULLAH UMRI<br>PROF. ZAHEERUDDIN</span></div><div><b>ACCESS ONLINE AT</b><span><a href="https://www.spiritofislam.co.in">www.spiritofislam.co.in</a></span></div>
  <div><b>SENIOR EDITOR</b><span>MOHAMMAD USMAN</span></div><div><b>DEPUTY EDITOR</b><span>SUBIA KAUSER</span></div>
 </div></section>
<section class="full toc">{parts.key_corner("tl")}{parts.key_corner("tr")}{parts.key_corner("bl")}{parts.key_corner("br")}
<h1>CONTENTS</h1><div class="hint">Click on a topic to read it</div><ol>'''
    for aid, t in TOC:
        n = pages.get(aid)
        s += f'<li><a href="#{aid}"><span class="pl">&#10010;</span><span class="tt">{H.escape(t)}</span><span class="dots"></span><span class="pn">{n:02d}</span></a></li>' if n else f'<li><a href="#{aid}"><span class="pl">&#10010;</span><span class="tt">{H.escape(t)}</span><span class="dots"></span><span class="pn">00</span></a></li>'
    s += '</ol></section>'
    s += jubilee(mode)
    return s


STAR = ('<pattern id="star" width="24" height="24" patternUnits="userSpaceOnUse">'
        '<g fill="none" stroke="var(--pat)" stroke-width=".7"><rect x="6" y="6" width="12" height="12"/>'
        '<rect x="6" y="6" width="12" height="12" transform="rotate(45 12 12)"/><circle cx="12" cy="12" r="2.2"/>'
        '<path d="M0 0 L3 3 M24 0 L21 3 M0 24 L3 21 M24 24 L21 21"/></g></pattern>')


def jubilee(mode):
    j = A[0]
    img = 'img/col/' if mode == 'col' else 'img/'
    paras = ''.join('<p>' + b['h'] + '</p>' for b in j['body'])
    return f'''<section class="full jub" id="jubilee">
<svg class="pat" viewBox="0 0 148 210" preserveAspectRatio="xMidYMid slice"><defs>{STAR}</defs><rect width="148" height="210" fill="url(#star)"/></svg>
<div class="jframe">{parts.ornament_frame(0.42)}</div>
<div class="jin">
 <div class="kick">Spirit of Islam celebrates</div>
 <div class="fifty"><span>50</span></div>
 <div class="yrs">YEARS OF <em>AL-RISALA</em></div>
 <div class="ribbon"><span>1976</span><i></i><span>2026</span></div>
 {paras}
 <div class="covs"><figure><img src="{img}d2.jpg" alt=""><figcaption>The first issue · 1976</figcaption></figure><figure><img src="{img}d5.jpg" alt=""><figcaption>English edition · 1984</figcaption></figure><figure><img src="{img}d7.jpg" alt=""><figcaption>Today · 2025</figcaption></figure></div>
 <div class="pigeon"><img src="img/Peogen-logo_{'gold' if mode == 'col' else 'white'}.png" alt=""></div>
</div></section>'''


def infocus(mode):
    ink = 'teal' if mode == 'col' else 'dark'
    q, by = INFOCUS_Q
    return f'''<section class="full infocus" id="infocus"><img class="bg" src="vec/infocus_{mode}.svg" alt="">
<h1>IN FOCUS</h1>
<div class="iftext"><div class="ifpic"><img src="img/Peogen-logo_{ink}.png" alt=""></div>
<p>{INFOCUS[0]}</p><p>{INFOCUS[1]}</p><p>{INFOCUS[2]}</p></div>
<div class="ifq"><p>{q}</p><div class="ifby">— {by}</div></div></section>'''


def build(plan, mode='col'):
    ctx = {'qn': 0, 'img': 'img/col/' if mode == 'col' else 'img/'}
    out = [front(plan, mode)]
    for a in A[1:]:
        if a['id'] == 'purpose':
            out.append(infocus(mode))
        out.append(article(a, plan, ctx))
        for qi in plan.get('fullq', {}).get(a['id'], []):
            st = 'ABCDE'[ctx['qn'] % 5]
            q, by = ALLQ[qi]
            out.append('<section class="qpage">' + parts.quote_box(q, by, QW, 174, ctx['img'] + QPHOTO[ctx['qn'] % len(QPHOTO)] + '.jpg', st, f'fp{ctx["qn"]}') + '</section>')
            ctx['qn'] += 1
    ids = [f'tail-{a["id"]}' for a in A[1:]] + ['news-start', 'news-end'] + [f'qend-{k}' for k in plan.get('quotes', {})]
    out.append('<div class="idx">' + ''.join(f'<a href="#{i}">.</a>' for i in ids) + '</div>')
    css = open(W + 'mag2.css').read()
    htmls = '\n'.join(out).replace('{IMG}', ctx['img'])
    if mode == 'col':
        htmls = htmls.replace('orn/flourish.png', 'orn/flourish_teal.png')
    return f'''<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Spirit of Islam {ISSUE}</title><style>{css}</style></head>
<body class="{mode}">{htmls}</body></html>'''
