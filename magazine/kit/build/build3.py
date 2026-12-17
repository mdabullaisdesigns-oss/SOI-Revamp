"""SOI magazine interior, v3 — follows the Nov–Dec 2026 InDesign file. build(plan, mode) -> html"""
import json, re, glob, html as H, os
import parts3 as P

W = '/home/claude/mag/build/'
A = json.load(open(W + 'content.json'))
import issue_changes as IC          # the client's changes for this issue (V0.02)
A = A[:1] + IC.apply(A[1:])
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
# honorific after the Prophet's name in every attribution (as in Nov–Dec 2026: "Prophet Muhammad ﷺ")
SAW = '<span class="saw">&#xFDFA;</span>'
ALLQ = [(q, re.sub(r'(Prophet Muhammad)(?!\s*(ﷺ|<span class="saw">))', r'\1 ' + SAW, by) if by else by) for q, by in ALLQ]
NWIDE = ()   # landscape event photos shown across the column
NARCH = ('13',)   # portrait event photos in the arch frame (owner chose key-corner A and arch C)
QPHOTO_FOR = {'god': 'f17'}   # owner asked for a different photo on this quote
QPHOTO = ['f01', 'f02', 'f03', 'f04', 'f05', 'f06', 'f07', 'f08', 'f09', 'f10', 'f11', 'f12', 'f13', 'f14', 'f15', 'f16']  # Pexels flower photos, see docs/photos/used.csv
QSTYLE = 'RKO'

TOC = [('jubilee', '50 Years of Al-Risala'), ('editorial', 'From the Editorial Director’s Desk'), ('tribute', 'A Golden Tribute'),
 ('farida', 'Prof Farida Khanam'), ('alrisala', 'Al-Risala'), ('purpose', 'The Question We Rarely Ask'), ('science', 'The Science of Life'),
 ('paradise', 'The Price of Paradise'), ('beststory', 'The Best Story'), ('god', 'God - A Source of Conviction'), ('destiny', 'Destiny and Free Will'),
 ('wonders', 'A World of Wonders'), ('interview', 'A Special Conversation'), ('dua', 'Dua Journal - Gift Edition'), ('heart', 'Guarding the Heart'),
 ('love', 'Towards Global Peace'), ('inner', 'Building the Inner Self'), ('moment', 'Seizing the Moment'), ('newsletter', 'CPS Newsletter'),
 ('mentor', 'Maulana Wahiduddin Khan Saheb'), ('faq', 'Your Questions Answered'), ('wog', 'The Word of God')]

# standard openings used in every issue (from the Nov–Dec 2026 magazine)
PEACE_INTRO = "We often talk of peace in the context of war. But this is a very narrow and restricted notion of peace. Peace is deeply linked with the entirety of human life. Peace is a complete ideology in itself. Peace is the only religion for both—man and the universe. It is the master-key that opens the doors to every success. Peace creates a favourable atmosphere for success in every endeavour. Without peace, no positive action—small or big—is possible."
FAQ_LEAD = "The remedy for ignorance is asking questions.<br><span class='nb'>(Prophet Muhammad <span class=\"saw\">&#xFDFA;</span>)</span>"
FAQ_INTRO = "The spirit of enquiry is the hallmark of an open society and the above saying of the Prophet aptly illustrates this principle. A culture of curiosity and open-mindedness will foster development in any society by motivating its members to learn enthusiastically and enrich their knowledge. This is because awareness of one’s ignorance is half of knowledge, as it becomes a stepping-stone to seeking and finding answers. A questioning mind is like a flowing river that is replenished with fresh thoughts and ideas and continues on its journey."
WOG_INTRO = "The Quran is the book of God. It has been preserved in its entirety since its revelation to the Prophet of Islam between CE 610 and 632. It is a book that brings glad tidings to humankind, along with divine admonition, and stresses the importance of man’s discovery of the Truth on a spiritual and intellectual level."

FARIDA_BIO = '<b>Prof Farida Khanam</b> is an author, editor, translator, public speaker and former professor of Islamic Studies at Jamia Millia Islamia, New Delhi. Among her books are ‘A Simple Guide to Islam’ and ‘A Study of World’s Major Religions’. She has translated into English many books authored by Maulana Wahiduddin Khan. Currently the chairperson of CPS International, she is a regular contributor of articles to various publications. Prof Khanam has edited Maulana’s English translation of the Quran and has also translated his Urdu commentary on the Quran into English. She can be reached at <b>info@cpsglobal.org</b>'
NEWS_ICON = {'Telugu Quran': 'globe', 'Unfold': 'globe'}


def rx(name, cls='ic'):
    """Remix icon (remixicon.com) from v3assets/rx."""
    t = open(W + f'v3assets/rx/{name}.svg').read()
    return re.sub(r'<svg[^>]*>', f'<svg class="{cls}" viewBox="0 0 24 24" fill="currentColor">', t, 1)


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


PEND = {}


def link_icon(url):
    for k, n in (('youtu', 'youtube-fill'), ('instagram', 'instagram-line'), ('facebook', 'facebook-circle-fill')):
        if k in url: return rx(n, 'ic ' + n.split('-')[0])
    return lucide("mouse-pointer-click")


def link_single(label, url):
    """Label, icon + address and the Click Here button on one line (website: click icon; YouTube/Instagram/Facebook: Remix brand icons)."""
    label = label or PEND.pop('label', '')
    lab = f'<span class="nlab">{label}</span>' if label else ''
    return (f'<div class="nlink1">{lab}<span class="nurl">{link_icon(url)}<a href="{href(url)}">{url}</a></span>'
            f'<a class="pill" href="{href(url)}">Click Here</a></div>')


def link_group(title, urls):
    """'Links of the programme' box: link icon in the title; each row: numbered diamond, the platform's Remix icon, 'Watch on X:' and Click Here."""
    rows = ''
    for i, u in enumerate(urls, 1):
        name, ic = plat(u) or ('the website', None)
        rows += (f'<div class="nrow"><div class="nl"><svg style="display:none" class="num" viewBox="0 0 24 24"><rect x="4.5" y="4.5" width="15" height="15" transform="rotate(45 12 12)" fill="#6f2a66" stroke="#fff" stroke-width="1"/><text x="12" y="15.2" text-anchor="middle" font-size="8.5" font-weight="700" fill="#fff" font-family="JUST, sans-serif">{i:02d}</text></svg><span class="wat">{link_icon(u)}{"Watch on " + name if name != "the website" else "Visit the website"}:</span>'
                 f'<a class="pill" href="{href(u)}">Click Here</a></div></div>')
    return f'<div class="ngroup"><div class="ngt">{rx("links-line", "ic lk")}<span>{title}</span></div><div class="nrows n{len(urls)}">{rows}</div></div>'


def credit(name):
    """Reporter credit ('Report by …') with the microphone icon; '~ Name, City' plain; an article's writer in italic serif, no icon."""
    if name.lower().startswith('report'):
        return f'<p class="credit rep">{lucide("mic-vocal")}<span>{name}</span></p>'
    if name.startswith('~'):
        return f'<p class="credit tilde"><span>{name}</span></p>'
    return f'<p class="credit writer"><img class="sig" src="v3assets/signature.svg" alt=""><span>{name}</span></p>'


NPH = ''.join(f'<i class="k {p}"></i>' for p in ('tl', 'tr', 'bl', 'br'))


GIFT_ICON = [('pages', 'book-open'), ('size', 'ruler'), ('cover', 'notebook'), ('sticker', 'sticker'), ('bookmark', 'bookmark'),
             ('gift bag', 'gift'), ('greeting', 'mail-open'), ('isbn', 'scan-barcode')]


def gift_box(items):
    seen, cells = set(), ''
    for x in items:
        t = re.sub('<[^>]+>', '', x).strip()
        key = t.split(':')[0].strip().lower()
        if key == 'pages' and 'pages' in seen:
            continue        # the Word file lists the page count twice
        seen.add(key)
        ic = next((v for k, v in GIFT_ICON if k in t.lower()), 'package-open')
        if ':' in t:
            h, rest = t.split(':', 1)
            body = f'<b>{h.strip()}</b><span>{rest.strip()}</span>'
        else:
            body = f'<b>{t}</b>'
        cells += f'<div class="gi"><span class="gic">{lucide(ic)}</span><div>{body}</div></div>'
    return f'<div class="gift"><div class="gt">{lucide("gift")}<span>Inside the Gift Box</span></div><div class="gg">{cells}</div></div>'


def para(b, aid, img, first=False):
    if b['t'] == 'h':
        return f'<h3 class="nh"><img class="nb12" src="v3assets/news_bullet_Asset_12.svg" alt=""><span>{b["h"]}</span></h3>'
    if b['t'] == 'ul' and aid == 'dua':
        return gift_box(b['items'])
    if b['t'] == 'ul':
        if aid == 'newsletter':
            urls = [m.group(0) for x in b['items'] for m in [re.search(URL, re.sub('<[^>]+>', '', x))] if m]
            return link_group('Links of the programme:', urls)
        return '<ul>' + ''.join(f'<li>{linkify(italicize(x))}</li>' for x in b['items']) + '</ul>'
    if b['t'] == 'img':
        n = [re.search(r"(\d+)", s).group(1) for s in b['src']]
        if aid == 'newsletter':
            if len(n) > 1:
                return '<div class="nprow">' + ''.join(f'<figure class="nph">{NPH}<img src="{img}d{k}.jpg" alt=""></figure>' for k in n) + '</div>'
            return ''.join(f'<figure class="nph arch"><img src="{img}d{k}.jpg" alt=""></figure>' if k in NARCH else f'<figure class="nph{" wide" if k in NWIDE else ""}">{NPH}<img src="{img}d{k}.jpg" alt=""></figure>' for k in n)
        if aid == 'dua':
            return '<div class="prow">' + ''.join(f'<img src="{img}d{k}.jpg" alt="">' for k in n) + '</div>'
        if b.get('cls') == 'person':
            return '<div class="pics person">' + ''.join(f'<img src="{img}d{k}.jpg" alt="">' for k in n) + '</div>'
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
        if re.fullmatch(r'[A-Z][\w ]{0,40}:', txt):     # a label such as "Website:" joins the link that follows
            PEND['label'] = txt
            return ''
        mc = re.search(r'\s+[—–-]\s*([A-Z][\w .]+)$', h)
        if mc:
            return f'<p>{italicize(h[:mc.start()])}</p>' + credit('~ ' + mc.group(1))
    h = italicize(h)
    cls = []
    if first: cls.append('drop')
    if aid == 'dua' and re.fullmatch(r'\s*<strong>Inside the Gift Box</strong>\s*', h):
        return ''
    if aid in ('interview', 'faq') and re.fullmatch(r'\s*(<em>)?\s*<strong>.*</strong>\s*(</em>)?\s*', h, re.S):
        cls.append('qq')
    if aid == 'wog' and re.fullmatch(r'\s*<strong>.*</strong>\s*', h, re.S):
        cls.append('verse')
    if 'drop' in cls and re.match(r'\s*[“”"]', h):
        h = re.sub(r'^\s*[“”"]', '', h); cls.append('oq')
    c = f' class="{" ".join(cls)}"' if cls else ''
    return f'<p{c}>{linkify(h)}</p>'


def header(a):
    aid, t, sub = a['id'], a['title'], a.get('sub', '')
    if aid == 'editorial':
        return (f'<header id="{aid}" class="ed"><h1 class="t0">FROM THE DESK OF THE EDITORIAL DIRECTOR</h1>'
                f'<div class="bio"><img src="img/col/farida.png" alt=""><p>{FARIDA_BIO}</p></div><img class="ornd" src="v3assets/orn_divider.svg" alt="">'
                f'<h2 class="t">{t}</h2><div class="sub">{sub}</div></header>')
    if aid in LABELS:
        return f'<header id="{aid}" class="hl">{P.label(LABELS[aid])}<h1 class="tb">{t}</h1></header>{P.divider()}'
    if aid == 'love':
        return (f'<header id="{aid}" class="gp"><h1 class="tk">TOWARDS GLOBAL PEACE</h1>{P.divider("#464276")}'
                f'<div class="gpi"><p>{PEACE_INTRO}</p><img class="dove" src="v3assets/dove.svg" alt=""></div><img class="ornd" src="v3assets/orn_divider_black.svg" alt="">'
                f'<h2 class="t">{a['title']}</h2></header>')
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


def beside_blurb(out):
    """The two paragraphs that run beside a blurb are set ragged-right: the narrow column would
    otherwise open wide gaps between words (no hyphenation is allowed)."""
    res, n = [], 0
    for x in out:
        if x.startswith('<aside class="blurb'):
            n = 2
        elif n and x.startswith('<p'):
            x = x.replace('<p class="', '<p class="bes ', 1) if x.startswith('<p class="') else x.replace('<p>', '<p class="bes">', 1)
            n -= 1
        res.append(x)
    return res


def article(a, plan, ctx):
    aid = a['id']
    body = list(a['body'])
    pass
    bl = a.get('blurbs') or []
    pidx = [k for k, b in enumerate(body) if b['t'] == 'p']
    spots = {}
    shifts = plan.get('bshift', {}).get(aid, [])
    for j, t in enumerate(bl):
        base = min(len(pidx) - 1, max(1, round(len(pidx) * (j + 1) / (len(bl) + 1)) - 1))
        sh = shifts[j] if j < len(shifts) else 0          # moved by the layout pass to avoid wide word gaps
        pos = pidx[min(len(pidx) - 3, max(1, base + sh))] if len(pidx) > 4 else pidx[base]   # never in the last paragraphs: a float there can spill onto the next article
        spots.setdefault(pos, []).append((j, t))
    if aid == 'newsletter':
        nb, pend = [], None
        for b in body:
            if b['t'] == 'h' and pend:
                nb.append(pend); pend = None
            if b['t'] == 'img' and len(b['src']) > 1:
                pend = b        # a pair of photos goes at the end of its item, so the text can fill the page first
                continue
            if b['t'] == 'img':
                # put the photo after the first paragraph of the same item
                j = len(nb) - 1
                while j > 0 and nb[j]['t'] != 'h': j -= 1
                nb.insert(min(len(nb), j + 2), b)
            else:
                nb.append(b)
        if pend: nb.append(pend)
        body = nb
    out, first, nh = [], True, 0
    last_any = max([k for k, b in enumerate(body) if b['t'] in ('p', 'ul') and not re.match(r'\s*(<em>)?\(~', b.get('h', ''))] or [-1])
    for k, b in enumerate(body):
        if aid == 'newsletter' and b['t'] == 'h':
            if nh:
                hid = ' hide' if f'sep{nh}' in plan.get('hidesep', []) else ''
                out.append(f'<div class="nsep{hid}" id="sep{nh}">' + '<img class="n11" src="v3assets/news_divider_Asset_11.svg" alt="">' + '</div>')
            nh += 1
        mq = None
        if mq and k == pidx[max(1, int(len(pidx) * 0.55))]:
            q, by = ALLQ[mq[0]]
            st = QSTYLE[ctx['qn'] % len(QSTYLE)]
            out.append('<div class="midq">' + P.quote_box(q, by, mq[1], ctx['img'] + QPHOTO[ctx['qn'] % len(QPHOTO)] + '.jpg', st, f'm{aid}{ctx["qn"]}') + '</div>')
            ctx['qn'] += 1
        for j, t in spots.get(k, []):
            side = 'L' if ctx['bl'] % 2 == 0 else 'R'
            ctx['bl'] += 1
            mar = plan.get('bmar', {}).get(f'bl-{aid}-{j}', 4.5)     # gap between blurb and text, tuned by fix_blurbs
            mst = f' style="margin-{"right" if side == "L" else "left"}:{mar}mm"'
            out.append(f'<aside class="blurb b{side}" id="bl-{aid}-{j}"{mst}><span class="bfr"><img src="v3assets/blurb_top.svg" style="height:26pt" alt=""><img class="bs" src="v3assets/blurb_s1.svg" alt=""><img src="v3assets/blurb_mid.svg" style="height:40pt" alt=""><img class="bs" src="v3assets/blurb_s2.svg" alt=""><img src="v3assets/blurb_bot.svg" style="height:30.92pt" alt=""></span><div>{t}</div></aside>')
        s = para(b, aid, ctx['img'], first and b['t'] == 'p' and aid not in ('newsletter', 'faq', 'wog', 'interview'))
        if b['t'] == 'p': first = False
        if k == last_any and aid != 'newsletter':
            if last_any < len(body) - 1 and re.match(r'\s*(<em>)?\(~', body[-1].get('h', '')):
                s = s[:-4] + f' <span class="end"><svg class="endbox" viewBox="0 0 10 10"><rect x="1.6" y="1.6" width="7.6" height="7.6" rx=".5" fill="#1d1d1b"/><rect x=".5" y=".5" width="7.2" height="7.2" fill="#fff" stroke="#1d1d1b" stroke-width=".9"/></svg></span><a class="tail" id="tail-{aid}"></a></p>' if s.endswith('</p>') else s
                out.append(s); continue
            if '<p class="credit' in s and s.startswith('<p>'):
                i = s.index('</p>')
                s = s[:i] + f' <span class="end"><svg class="endbox" viewBox="0 0 10 10"><rect x="1.6" y="1.6" width="7.6" height="7.6" rx=".5" fill="#1d1d1b"/><rect x=".5" y=".5" width="7.2" height="7.2" fill="#fff" stroke="#1d1d1b" stroke-width=".9"/></svg></span>' + s[i:] + f'<div class="tail" id="tail-{aid}"></div>'
            elif s.endswith('</p>') and 'class="credit' not in s:
                s = s[:-4] + f' <span class="end"><svg class="endbox" viewBox="0 0 10 10"><rect x="1.6" y="1.6" width="7.6" height="7.6" rx=".5" fill="#1d1d1b"/><rect x=".5" y=".5" width="7.2" height="7.2" fill="#fff" stroke="#1d1d1b" stroke-width=".9"/></svg></span><a class="tail" id="tail-{aid}"></a></p>'
            elif s.endswith('</li></ul>'):
                s = s[:-10] + f' <span class="end"><svg class="endbox" viewBox="0 0 10 10"><rect x="1.6" y="1.6" width="7.6" height="7.6" rx=".5" fill="#1d1d1b"/><rect x=".5" y=".5" width="7.2" height="7.2" fill="#fff" stroke="#1d1d1b" stroke-width=".9"/></svg></span><a class="tail" id="tail-{aid}"></a></li></ul>'
            else:
                s = s + f'<div class="tail" id="tail-{aid}"></div>'
        out.append(s)
    extra = ''
    if plan.get('note') == aid:
        g = plan.get('flm', {}).get(aid, 8)
        extra += (f'<img class="flourish" src="{ctx["fl"]}" style="width:{plan.get("flw", {}).get(aid, 26)}mm;margin-top:{g}mm" alt="">'
                  f'<div class="inote" style="margin-top:{g}mm"><p>{IC.NOTE}</p></div><div class="tail" id="qend-{aid}"></div>')
    for v in plan.get('quotes', {}).get(aid, []):
        qi, h = v[0], v[1]
        q, by = ALLQ[qi]
        st = QSTYLE[ctx['qn'] % len(QSTYLE)]
        if aid == 'newsletter':
            extra += (f'<div class="nsep nend" style="margin-top:{plan.get("flm", {}).get(aid, 6)}mm"><img class="n11" src="v3assets/news_divider_Asset_11.svg" alt=""></div><div class="tq"><img class="tqi" src="v3assets/quote_icon_Asset_9.svg" alt=""><div><p>{q}</p>'
                      f'{"<p class=tqb>" + by + "</p>" if by else ""}</div></div><div class="tail" id="qend-{aid}"></div>')
            continue
        ph = v[2] if len(v) > 2 else QPHOTO[ctx['qn'] % len(QPHOTO)]
        from PIL import Image as _I
        asp = _I.open(W + f'img/col/{ph}.jpg').size; asp = asp[0] / asp[1]
        qw = min(347.5, h * asp); qh = qw / asp          # the whole photo, never cropped
        fl = '' if aid in plan.get('qnofl', []) else f'<img class="flourish" src="{ctx["fl"]}" style="width:{plan.get("flw", {}).get(aid, 20)}mm" alt="">'
        extra += fl + P.quote_box(q, by, qh, ctx['img'] + ph + '.jpg', st, f'{aid}{ctx["qn"]}', W=qw, printbw=plan.get('print', False))
        extra += f'<div class="tail" id="qend-{aid}"></div>'
        ctx['qn'] += 1
    if not extra and aid not in ('newsletter',):
        extra = f'<img class="flourish" src="{ctx["fl"]}" style="width:{plan.get("flw", {}).get(aid, 22)}mm;margin-top:{plan.get("flm", {}).get(aid, 6)}mm" alt="">'
    cls = 'art news' if aid == 'newsletter' else f'art a-{aid}'
    if aid in plan.get('tight', ()): cls += ' tight'
    if aid in plan.get('tighter', ()): cls += ' tighter'
    if aid in plan.get('tight2', ()): cls += ' tight2'
    if aid in plan.get('nofl', ()): extra = ''
    mark = '<div class="tail" id="news-start"></div>' if aid == 'newsletter' else ''
    end = '<div class="tail" id="news-end"></div>' if aid == 'newsletter' else ''
    out = beside_blurb(out)
    return f'<section class="{cls}">{mark}{header(a)}<div class="body">{"".join(out)}{'' if f'tail-{aid}' in ''.join(out) else f'<div class="tail" id="tail-{aid}"></div>'}</div>{end}{extra}</section>'


def placeholder(name):
    """An empty full page; compose() puts the page from the previous issue's file here."""
    return f'<section class="full ph" id="ph-{name}"></section>'


# Fixed places, whatever the order of the Word file:
# start: editorial, In Focus, Personal Experiences, Journey Towards God-Realization; end: FAQ, Towards Global Peace, newsletter, Word of God
FIRST = ['editorial', 'science', 'purpose', 'jubilee']
LAST = ['faq', 'love', 'newsletter', 'wog']


def credit_end():
    """Articles whose last line is a writer credit: the end space is measured above the credit."""
    return {a['id'] for a in A[1:] if a['body'] and re.match(r'\s*(<em>)?\(~', a['body'][-1].get('h', ''))}


def ordered():
    by = {a['id']: a for a in A[1:]}
    ids = [i for i in FIRST if i in by] + [a['id'] for a in A[1:] if a['id'] not in FIRST + LAST] + [i for i in LAST if i in by]
    return [by[i] for i in ids]


def contents(plan):
    pages = plan.get('pages', {})
    rows = ''
    order = ['editorial', 'science', 'purpose', 'jubilee'] + [a['id'] for a in ordered()][3:]
    td = dict(TOC)
    for aid, t in [(i, td[i]) for i in order if i in td]:
        n = pages.get(aid)
        rows += f'<li><a href="#{"jubilee2" if aid == "jubilee" else aid}"><span class="pl"><img class="plus" src="v3assets/toc_plus.svg" alt=""></span><span class="tt">{H.escape(t.upper())}</span><span class="pn">{(f"{n:02d}" if n else "00")}</span></a></li>'
    return (f'<section class="full toc" id="contents"><h1>CONTENTs</h1><img class="tocorn" src="v3assets/toc_divider.svg" alt="">'
            f'<div class="hint">(Click on a topic to read the corresponding article.)</div><ol>{rows}</ol><div class="tstars">***</div></section>')


STAR = ('<pattern id="star" width="24" height="24" patternUnits="userSpaceOnUse"><g fill="none" stroke="#d9cfb8" stroke-width=".6">'
        '<rect x="6" y="6" width="12" height="12"/><rect x="6" y="6" width="12" height="12" transform="rotate(45 12 12)"/></g></pattern>')


STARG = ('<pattern id="starg" width="20" height="20" patternUnits="userSpaceOnUse"><g fill="none" stroke="#D4B26A" stroke-opacity=".28" stroke-width=".45">'
         '<rect x="5" y="5" width="10" height="10"/><rect x="5" y="5" width="10" height="10" transform="rotate(45 10 10)"/></g></pattern>')


PRINT = [False]


def jubilee(mode):
    """Two-page opener for the 50th year of Al-Risala. Page 1 uses the owner's artwork (img/col/jubilee_art.*) when present."""
    j = A[0]
    img = 'img/col/'
    paras = ''.join('<p>' + b['h'] + '</p>' for b in j['body'])
    covers = ''.join(f'<figure><img src="{img}d{k}.jpg" alt=""></figure>' for k in (2, 3, 4, 5, 6, 7))
    art = W + 'img/col/' + ('jubilee_art_print.jpg' if PRINT[0] else 'jubilee_art.jpg')
    if art:
        p1 = (f'<section class="full jubA art" id="jubilee"><img class="jart" src="img/col/{os.path.basename(art)}" alt="">'
              '<div class="jtop"><div class="kick">Celebrating</div><div class="jname">Fifty Years of <em>Al-Risala</em></div>'
              '<div class="jyrs">1976 <i></i> 2026</div></div></section>')
    else:
        p1 = f'''<section class="full jubA" id="jubilee">
<svg class="pat" viewBox="0 0 148 210" preserveAspectRatio="none"><defs>{STARG}<linearGradient id="jg" x1="0" y1="0" x2=".35" y2="1"><stop offset="0" stop-color="#014358"/><stop offset=".45" stop-color="#2d7f93"/><stop offset="1" stop-color="#464276"/></linearGradient></defs><rect width="148" height="210" fill="url(#jg)"/></svg>
<div class="jarch"></div>
<div class="jin">
 <div class="kick">Celebrating</div>
 <svg class="fifty" viewBox="0 0 120 70"><defs><linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FBE7A6"/><stop offset=".55" stop-color="#D9B46A"/><stop offset="1" stop-color="#A9792E"/></linearGradient></defs><text x="60" y="62" text-anchor="middle" font-family="Cita" font-weight="700" font-size="80" fill="url(#gold)">50</text></svg>
 <div class="yrs">YEARS OF <em>AL-RISALA</em></div>
 <div class="ribbon"><span>1976</span><i></i><span>2026</span></div>
</div></section>'''
    p2 = f'''<section class="full jubB">
<img class="spr l" src="img/col/jub_sprig_l.png" alt=""><img class="spr r" src="img/col/jub_sprig_r.png" alt="">
<h1 class="jt">FIVE DECADES IN PRINT</h1><div class="jyrs2">1976 <i></i> 2026</div>
<div class="jtext">{paras}</div>
<div class="covgrid">{covers}</div>
<img class="bq" src="img/col/jub_wreath.png" alt="">
</section>'''
    return p1, p2.replace('<section class="full jubB">', '<section class="full jubB" id="jubilee2">', 1)


def build(plan, mode='col'):
    ctx = {'qn': 0, 'bl': 0, 'img': 'img/col/' if mode == 'col' else 'img/', 'fl': 'v3assets/flourish_dt.png' if mode == 'col' else 'orn/flourish.png'}
    PRINT[0] = bool(plan.get('print'))
    jA, jB = jubilee(mode)
    # page 3: the 50 years of Al-Risala announcement (the Public Notice moves to the inside back cover)
    out = [jA, placeholder('mast'), contents(plan)]
    for a in ordered():
        out.append(article(a, plan, ctx))
        if a['id'] == 'editorial':
            out.append(placeholder('infocus'))
        if a['id'] == 'purpose':
            out.append(jB)
        for qi in []:
            q, by = ALLQ[qi]
            st = QSTYLE[ctx['qn'] % len(QSTYLE)]
            out.append('<section class="qpage">' + P.quote_box(q, by, 495, ctx['img'] + QPHOTO[ctx['qn'] % len(QPHOTO)] + '.jpg', st, f'fq{ctx["qn"]}') + '</section>')
            ctx['qn'] += 1
    ids = [f'tail-{a["id"]}' for a in A[1:]] + ['news-start', 'news-end', 'ph-mast', 'ph-infocus', 'contents', 'jubilee', 'jubilee2'] + [f'qend-{k}' for k in plan.get('quotes', {})]
    ids = list(ids) + [f'sep{n}' for n in range(1, 40)] + [f'bl-{a["id"]}-{j}' for a in A[1:] for j in range(len(a.get('blurbs') or []))]
    out.append('<div class="idx">' + ''.join(f'<a href="#{i}">.</a>' for i in ids) + '</div>')
    css = open(W + 'mag3.css').read()
    return f'''<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Spirit of Islam</title><style>{css}</style></head>
<body class="{mode}{' printbw' if plan.get('print') else ''}">{"".join(out)}</body></html>'''
