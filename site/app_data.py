#!/usr/bin/env python3
"""Issue data for the Flutter app.

Reads the issue pages that build_site.py has already written
(dist/issues/<slug>/index.html) and writes one JSON file per issue to
dist/assets/issue/<slug>.json, so the app never has to read HTML:

    {"v": 1, "slug", "number", "period", "label", "pdf",
     "articles": [{"id", "num", "kicker", "title", "tt", "meta": [..],
                   "audio": url | null, "dur": seconds, "s": [sentence start times],
                   "b": [blocks]}],
     "quiz": {"seconds": 30, "questions": [...]} | null}

A block is {"k": kind, "r": runs} for a line of text, or
{"k": kind, "l": label?, "b": [blocks]} for a box that holds other blocks.
A run is [text, sentence, style, link]: sentence is the index into "s"
(-1 when the text is not read aloud), style is a mix of the letters
b (bold), i (italic), r (Quran or Hadith reference), a (link), and the
trailing items are left out when they are empty.

Nothing that build_site.py already writes is changed. Run it on its own with
    python3 site/app_data.py [--out dist]
"""
import base64
import glob
import hashlib
import html
import json
import os
import re
import sys
from html.parser import HTMLParser

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VOID = {"br", "img", "input", "link", "meta", "hr", "source", "wbr", "col", "area", "base", "embed", "param", "track"}
SKIP = {"svg", "script", "style", "button", "audio", "video", "noscript", "template"}

# class on a direct child of .ev-body -> block kind
TEXT_KINDS = {"ev-first": "first", "ev-lead": "lead", "ev-fn": "fn", "ev-byline": "byline", "ev-bismillah": "bismillah",
              "ev-first-q": "firstq", "ev-contact": "contact", "ev-h": "h", "ev-qh": "qh", "ev-intro-text": "p",
              "ev-sign-links": "links", "ev-book-links": "links"}
BOX_KINDS = {"ev-quote": "quote", "ev-thought": "thought", "ev-ayah": "ayah", "ev-note": "note", "ev-intro": "intro",
             "ev-news": "news", "ev-sign": "sign", "ev-books": "books", "ev-book": "book", "ev-list": "list"}


class Node:
    __slots__ = ("tag", "attrs", "kids", "parent")

    def __init__(self, tag, attrs, parent):
        self.tag, self.attrs, self.kids, self.parent = tag, attrs, [], parent

    @property
    def cls(self):
        return (self.attrs.get("class") or "").split()

    def find_all(self, pred):
        for k in self.kids:
            if isinstance(k, Node):
                if pred(k):
                    yield k
                yield from k.find_all(pred)

    def find(self, pred):
        return next(self.find_all(pred), None)

    def text(self):
        out = []
        for k in self.kids:
            if isinstance(k, str):
                out.append(k)
            elif k.tag not in SKIP and k.attrs.get("aria-hidden") != "true":
                out.append(k.text())
        return "".join(out)


class Tree(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.root = Node("#root", {}, None)
        self.cur = self.root

    def handle_starttag(self, tag, attrs):
        n = Node(tag, dict(attrs), self.cur)
        self.cur.kids.append(n)
        if tag not in VOID:
            self.cur = n

    def handle_startendtag(self, tag, attrs):
        self.cur.kids.append(Node(tag, dict(attrs), self.cur))

    def handle_endtag(self, tag):
        if tag in VOID:
            return
        n = self.cur
        while n is not None and n.tag != tag:
            n = n.parent
        if n is not None and n.parent is not None:
            self.cur = n.parent

    def handle_data(self, data):
        self.cur.kids.append(data)


def clean(s):
    return re.sub(r"\s+", " ", s).strip()


class Article:
    def __init__(self, images):
        self.times = []
        self.images = images

    def image(self, src):
        """Pictures written into the page as data: URLs are saved once as files
        next to the issue data (assets/issue/img/<hash>.<ext>)."""
        m = re.match(r"data:image/(\w+);base64,(.+)", src, re.S)
        if not m:
            return src
        raw = base64.b64decode(m.group(2))
        ext = {"jpeg": "jpg"}.get(m.group(1), m.group(1))
        name = hashlib.sha1(raw).hexdigest()[:16] + "." + ext
        self.images[name] = raw
        return "/assets/issue/img/" + name

    def sentence(self, node):
        try:
            t = round(float(node.attrs.get("data-t", "")), 2)
        except ValueError:
            t = self.times[-1] if self.times else 0.0
        self.times.append(t)
        return len(self.times) - 1

    def runs(self, node, sid=-1, style="", href=""):
        out = []

        def walk(n, sid, style, href):
            for k in n.kids:
                if isinstance(k, str):
                    out.append([k, sid, style, href])
                    continue
                if k.tag in SKIP or k.attrs.get("aria-hidden") == "true":
                    continue
                if k.tag == "br":
                    out.append(["\n", sid, style, href])
                    continue
                s2, st2, h2 = sid, style, href
                c = k.cls
                if "ev-s" in c:
                    s2 = self.sentence(k)
                if k.tag in ("b", "strong") and "b" not in st2:
                    st2 += "b"
                if k.tag in ("em", "i", "cite") and "i" not in st2:
                    st2 += "i"
                if "ev-ref" in c and "r" not in st2:
                    st2 += "r"
                if k.tag == "a" and k.attrs.get("href"):
                    h2 = k.attrs["href"]
                    if "a" not in st2:
                        st2 += "a"
                walk(k, s2, st2, h2)

        walk(node, sid, style, href)
        # join neighbours with the same sentence, style and link, squeeze spaces
        merged = []
        for r in out:
            r[0] = re.sub(r"[ \t\r\n\f\v]+", " ", r[0]) if r[0] != "\n" else "\n"
            if merged and merged[-1][1:] == r[1:] and r[0] != "\n" and merged[-1][0] != "\n":
                merged[-1][0] += r[0]
            else:
                merged.append(r)
        while merged and not merged[0][0].strip() and merged[0][0] != "\n":
            merged.pop(0)
        while merged and not merged[-1][0].strip():
            merged.pop()
        if merged:
            merged[0][0] = merged[0][0].lstrip()
            merged[-1][0] = merged[-1][0].rstrip()
        res = []
        prev_space = False
        for text, s, st, h in merged:
            if prev_space and text.startswith(" "):
                text = text[1:]
            if not text:
                continue
            prev_space = text.endswith(" ")
            row = [text, s, st, h]
            if row[3] == "":
                row.pop()
                if row[2] == "":
                    row.pop()
                    if row[1] == -1:
                        row.pop()
            res.append(row)
        return res

    def blocks(self, parent):
        out = []
        loose = []

        def flush():
            if loose:
                tmp = Node("p", {}, None)
                tmp.kids = list(loose)
                r = self.runs(tmp)
                if r:
                    out.append({"k": "p", "r": r})
                loose.clear()

        for k in parent.kids:
            if isinstance(k, str) or k.tag in ("span", "b", "strong", "em", "i", "a", "small", "cite", "br"):
                if isinstance(k, Node) and k.tag != "br" and k.attrs.get("aria-hidden") == "true":
                    continue
                if isinstance(k, Node) and "ev-note-label" in k.cls:
                    continue
                loose.append(k)
                continue
            flush()
            if k.tag in SKIP or k.attrs.get("aria-hidden") == "true":
                if "ev-end" in k.cls:
                    out.append({"k": "end"})
                continue
            c = k.cls
            if "ev-note-person" in c:
                img = k.find(lambda n: n.tag == "img")
                qp = k.find(lambda n: "ev-note-quote" in n.cls)
                item = {"k": "person"}
                if img is not None:
                    item["img"] = self.image(img.attrs.get("src", ""))
                    item["alt"] = img.attrs.get("alt", "")
                if qp is not None:
                    sig = [x for x in qp.kids if isinstance(x, Node) and x.tag == "span"]
                    for x in sig:
                        qp.kids.remove(x)
                    item["r"] = self.runs(qp)
                    if sig:
                        item["by"] = clean(sig[-1].text())
                out.append(item)
                continue
            if k.tag == "img":
                out.append({"k": "img", "img": self.image(k.attrs.get("src", "")), "alt": k.attrs.get("alt", "")})
                continue
            box = next((BOX_KINDS[x] for x in c if x in BOX_KINDS), None)
            if box or (k.tag in ("blockquote", "aside", "article", "ol", "ul", "div") and "ev-end" not in c
                        and not any(x in TEXT_KINDS for x in c)):
                kind = box or {"blockquote": "quote", "aside": "note", "article": "news", "ol": "list", "ul": "list"}.get(k.tag, "box")
                item = {"k": kind}
                lab = k.find(lambda n: "ev-note-label" in n.cls)
                if lab is not None:
                    item["l"] = clean(lab.text())
                if k.tag in ("ol", "ul"):
                    item["o"] = k.tag == "ol"
                    item["b"] = [{"k": "li", "r": self.runs(li)} for li in k.kids if isinstance(li, Node) and li.tag == "li"]
                else:
                    inner = self.blocks(k)
                    item["b"] = inner
                if item.get("b"):
                    out.append(item)
                continue
            if "ev-end" in c:
                out.append({"k": "end"})
                continue
            kind = next((TEXT_KINDS[x] for x in c if x in TEXT_KINDS), None)
            if kind is None:
                kind = {"h2": "h", "h3": "h", "h4": "h4", "h5": "h4", "li": "li"}.get(k.tag, "p")
            r = self.runs(k)
            if r:
                out.append({"k": kind, "r": r})
        flush()
        return out


def js_literal_to_json(src):
    """Turn a JavaScript array/object literal (unquoted keys, single quotes,
    trailing commas, comments) into a JSON string."""
    out, i, n = [], 0, len(src)
    while i < n:
        c = src[i]
        if c in "\"'":
            q, j, buf = c, i + 1, []
            while j < n and src[j] != q:
                if src[j] == "\\" and j + 1 < n:
                    nxt = src[j + 1]
                    buf.append({"'": "'", '"': '\\"'}.get(nxt, "\\" + nxt))
                    j += 2
                    continue
                buf.append('\\"' if src[j] == '"' else src[j])
                j += 1
            out.append('"' + "".join(buf) + '"')
            i = j + 1
        elif src.startswith("//", i):
            j = src.find("\n", i)
            i = n if j < 0 else j
        elif src.startswith("/*", i):
            j = src.find("*/", i)
            i = n if j < 0 else j + 2
        elif c.isalpha() or c in "_$":
            j = i
            while j < n and (src[j].isalnum() or src[j] in "_$"):
                j += 1
            word = src[i:j]
            k = j
            while k < n and src[k] in " \t\r\n":
                k += 1
            if k < n and src[k] == ":" and word not in ("true", "false", "null"):
                out.append('"' + word + '"')
            else:
                out.append(word)
            i = j
        else:
            out.append(c)
            i += 1
    s = "".join(out)
    s = re.sub(r",(\s*[\]}])", r"\1", s)
    return s


def quiz_for(slug, page):
    seconds = 30
    m = re.search(r"var SECONDS\s*=\s*(\d+)", page)
    if m:
        seconds = int(m.group(1))
    qs = None
    qf = os.path.join(ROOT, "issues", slug, "quiz.json")
    if os.path.exists(qf):
        qs = json.load(open(qf, encoding="utf-8")).get("questions")
    if not qs:
        m = re.search(r"var QUESTIONS\s*=\s*", page)
        if m:
            start = m.end()
            depth, j, q = 0, start, None
            while j < len(page):
                ch = page[j]
                if q:
                    if ch == "\\":
                        j += 2
                        continue
                    if ch == q:
                        q = None
                elif ch in "\"'":
                    q = ch
                elif ch in "[{":
                    depth += 1
                elif ch in "]}":
                    depth -= 1
                    if depth == 0:
                        j += 1
                        break
                j += 1
            lit = page[start:j]
            try:
                qs = json.loads(lit)
            except ValueError:
                qs = json.loads(js_literal_to_json(lit))
    if not qs:
        return None
    clean_qs = []
    for q in qs:
        link = q.get("link", "")
        clean_qs.append({"q": q["q"], "options": [[o[0], o[1] if len(o) > 1 else ""] for o in q["options"]],
                         "answer": q["answer"], "article": q.get("article", ""),
                         "link": link[4:] if link.startswith("soi-") else link,
                         "page": q.get("page"), "rationale": q.get("rationale", "")})
    return {"seconds": seconds, "questions": clean_qs}


def export_issue(slug, page, meta, images):
    t = Tree()
    t.feed(page)
    items = list(t.root.find_all(lambda n: n.tag == "section" and "ev-item" in n.cls and n.attrs.get("id", "").startswith("soi-")))
    arts = []
    for sec in items:
        a = Article(images)
        tab = sec.find(lambda n: "ev-tab" in n.cls)
        if tab is None:
            continue
        num = sec.find(lambda n: "ev-num" in n.cls)
        kick = sec.find(lambda n: "ev-kicker" in n.cls)
        title = sec.find(lambda n: "ev-tab-title" in n.cls)
        ts = title.find(lambda n: "ev-s" in n.cls) if title is not None else None
        tt = None
        if ts is not None:
            try:
                tt = round(float(ts.attrs.get("data-t")), 2)
            except (TypeError, ValueError):
                tt = None
        mt = sec.find(lambda n: "ev-meta" in n.cls)
        metas = [clean(x.text()) for x in mt.kids if isinstance(x, Node)] if mt is not None else []
        metas = [x for x in metas if x and x != "·"]
        pl = sec.find(lambda n: "ev-player" in n.cls)
        audio, dur = None, None
        if pl is not None:
            au = pl.find(lambda n: n.tag == "audio")
            audio = au.attrs.get("src") if au is not None else None
            try:
                dur = round(float(pl.attrs.get("data-duration")), 2)
            except (TypeError, ValueError):
                dur = None
        body = sec.find(lambda n: "ev-body" in n.cls)
        blocks = a.blocks(body) if body is not None else []
        while blocks and blocks[-1].get("k") == "end":
            blocks.pop()
        art = {"id": sec.attrs["id"][4:], "num": clean(num.text()) if num is not None else "",
               "kicker": clean(kick.text()) if kick is not None else "",
               "title": clean(title.text()) if title is not None else "", "meta": metas}
        if tt is not None:
            art["tt"] = tt
        if audio:
            art["audio"] = audio
            if dur:
                art["dur"] = dur
        art["s"] = a.times
        art["b"] = blocks
        arts.append(art)
    label = ""
    m = re.search(r'<meta name="soi-issue" content="[^"]*" data-label="([^"]*)"', page)
    if m:
        label = html.unescape(m.group(1))
    return {"v": 1, "slug": slug, "number": meta.get("number"), "period": meta.get("period", ""), "label": label,
            "pdf": meta.get("pdf", ""), "articles": arts, "quiz": quiz_for(slug, page)}


def export(out_dir):
    manifest = {}
    mf = os.path.join(out_dir, "issues.json")
    if os.path.exists(mf):
        data = json.load(open(mf, encoding="utf-8"))
        for i in (data.get("issues", []) if isinstance(data, dict) else data):
            manifest[i["slug"]] = i
    dest = os.path.join(out_dir, "assets", "issue")
    os.makedirs(dest, exist_ok=True)
    n = 0
    images = {}
    for f in sorted(glob.glob(os.path.join(out_dir, "issues", "*", "index.html"))):
        slug = os.path.basename(os.path.dirname(f))
        if not re.fullmatch(r"\d{4}-\d{2}", slug):
            continue
        data = export_issue(slug, open(f, encoding="utf-8").read(), manifest.get(slug, {}), images)
        if not data["articles"]:
            continue
        with open(os.path.join(dest, slug + ".json"), "w", encoding="utf-8") as fh:
            json.dump(data, fh, ensure_ascii=False, separators=(",", ":"))
        n += 1
    if images:
        os.makedirs(os.path.join(dest, "img"), exist_ok=True)
        for name, raw in images.items():
            with open(os.path.join(dest, "img", name), "wb") as fh:
                fh.write(raw)
    return n


if __name__ == "__main__":
    out = sys.argv[sys.argv.index("--out") + 1] if "--out" in sys.argv else "dist"
    out = out if os.path.isabs(out) else os.path.join(ROOT, out)
    print("app data:", export(out), "issues ->", os.path.join(out, "assets", "issue"))
