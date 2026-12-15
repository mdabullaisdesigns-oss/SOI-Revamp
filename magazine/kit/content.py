import re, html, json
S=open('/home/claude/soi2701/issue.html').read()
B=re.findall(r'<(h1|h3|p|ul)[^>]*>(.*?)</\1>',S,re.S)
def clean(b):
    b=re.sub(r'\s+',' ',b).strip()
    b=re.sub(r'<(?!/?(em|strong|sup)\b)[^>]+>','',b)
    return b
def txt(i): return html.unescape(re.sub(r'<[^>]+>','',B[i][1])).strip()
def imgs(i): return re.findall(r'src="media/([^"]+)"',B[i][1])
# unambiguous typo fixes (from the proofreading notes)
FIX=[('15<sup>th</sup> years','15<sup>th</sup> year'),('Wahiddudin','Wahiduddin'),('a small volunteers of individuals','a small band of volunteers'),
     ('reflect?.”','reflect?”'),('Bookssection','Books section'),('</strong>section','</strong> section'),('The Times Of India','The Times of India'),('Maulana ji’s articles in <em>Al-Risala</em>, indicate','Maulana ji’s articles in <em>Al-Risala</em> indicate'),
     ('Maulana ji’s articles in Al-Risala, indicate','Maulana ji’s articles in Al-Risala indicate'),('(23:115)','(23: 115)'),('Qur’an','Quran'),('two-fold','twofold'),('all knowing and all-aware','all-knowing and all-aware'),('straight path (10: 25)','straight path. (10: 25)')]
PEOPLE={'image1.jpeg','image8.jpg','image11.jpeg','image12.jpeg','image13.jpeg','image14.jpeg','image15.jpeg'}
def body(lo,hi,skip=(),head_bold=False):
    out=[]
    for i in range(lo,hi+1):
        if i in skip: continue
        t,b=B[i]; c=clean(b)
        for a,z in FIX: c=c.replace(a,z)
        if t=='ul':
            items=[clean(x) for x in re.findall(r'<li>(.*?)</li>',b,re.S)]
            for a,z in FIX: items=[x.replace(a,z) for x in items]
            out.append({'t':'ul','items':items}); continue
        if imgs(i):
            keep=[x for x in imgs(i) if x not in PEOPLE]
            if keep: out.append({'t':'img','src':keep})
            continue
        if not txt(i): continue
        if t=='h3' or (head_bold and re.fullmatch(r'<strong>[^<]{3,80}</strong>',c)):
            out.append({'t':'h','h':re.sub(r'</?strong>','',c)}); continue
        out.append({'t':'p','h':c})
    return out
def blurbs(*ix): return [clean(B[i][1]) for i in ix]
A=[]
A.append(dict(id='jubilee',kind='jubilee',title='50 Years of <em>Al-Risala</em>',body=body(1,2)))
A.append(dict(id='editorial',kind='article',label='From the Desk of the Editorial Director',title='A Reflective Heart',sub='Learning From Everyday Events',body=body(6,13),blurbs=blurbs(15),toc='From the Editorial Director’s Desk'))
A.append(dict(id='tribute',kind='article',title='A Golden Tribute',body=body(18,26),blurbs=blurbs(28),byline_last=True,dropped=['Narayani Ganesh photo (person)']))
A.append(dict(id='farida',kind='article',title='Prof. Farida Khanam',sub='Her Fundamental Role in the <em>Al-Risala</em> Mission',body=body(30,42),blurbs=blurbs(44,45),byline_last=True,dropped=['Prof Farida Khanam photo (person)'] if False else []))
A.append(dict(id='alrisala',kind='article',title='<em>Al-Risala</em>',sub='A Magazine, A Movement, A Mission',body=body(48,58),covers=imgs(47),toc='Al-Risala: A Magazine, A Movement, A Mission'))
def art(id,ti,si,lo,hi,bl,**k): A.append(dict(id=id,kind='article',title=txt(ti),sub=txt(si),body=body(lo,hi),blurbs=blurbs(*bl) if bl else [],**k))
art('purpose',59,60,61,69,[71])
art('science',72,73,74,93,[95])
art('paradise',96,97,98,106,[108])
art('beststory',109,110,111,118,[120])
art('god',121,122,123,129,[131])
art('destiny',132,133,134,140,[142])
art('wonders',143,144,145,154,[156])
A.append(dict(id='interview',kind='interview',title='A Special Conversation',sub='with Mr Qasim Sahib Amin Sahib (Hallur), Muddebihal',body=body(159,185),dropped=['photo of Mr Qasim Sahib (person)']))
A.append(dict(id='dua',kind='book',title='A Thoughtful Companion for a Life of Prayer',sub='<em>Dua Journal: Gift Edition</em> · Goodword Books',body=body(187,202),toc='Dua Journal: Gift Edition'))
art('heart',203,204,205,213,[215])
art('love',216,217,218,227,[229],label='Towards Global Peace')
art('inner',230,231,232,240,[])
art('moment',241,242,243,250,[])
A.append(dict(id='newsletter',kind='newsletter',title='CPS Newsletter',body=body(252,300,head_bold=True),dropped=['5 event photos with people (newsletter)']))
A.append(dict(id='mentor',kind='article',title='Maulana Wahiduddin Khan Saheb',sub='My Mentor',body=body(302,315),blurbs=[],byline_last=True,toc='Maulana Wahiduddin Khan Saheb: My Mentor'))
A.append(dict(id='faq',kind='faq',title='Your Questions Answered',body=body(317,363)))
A.append(dict(id='wog',kind='wog',title='The Word of God',sub='From the Scriptures',body=body(365,369)))
for a in A:
    if a['id']=='love': a['title']='The Power of Love'; a['sub']='Towards Global Peace'
json.dump(A,open('content.json','w'),ensure_ascii=False,indent=1)
print(len(A),[ (a['id'],len(a['body'])) for a in A])
for a in A:
  for b in a['body']:
    if b['t']=='h' and b['h'].rstrip().endswith(':'): b['t']='p'; b['h']='<strong>'+b['h']+'</strong>'
json.dump(A,open('content.json','w'),ensure_ascii=False,indent=1)
