#!/usr/bin/env python3
"""Static checks for the Gooseberry OS website (standard library only).

Checks every *.html page in the site root, blog/ and apt/:
- lang attribute, exactly one <h1>, <title> and meta description lengths
- canonical URL, Open Graph tags (index page), JSON-LD parses
- every <img> has an alt attribute; width and height are set
- internal links: local files exist, #fragments exist on the target page
Exit status 0 when all checks pass.
"""
import json
import os
import sys
from html.parser import HTMLParser
from urllib.parse import urlparse

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SITE = "https://gooseberryos.org"


class Page(HTMLParser):
    def __init__(self):
        super().__init__()
        self.lang = None
        self.h1 = 0
        self.title = ""
        self._in_title = False
        self.meta = {}
        self.links = []          # (tag, attr value)
        self.ids = set()
        self.imgs = []           # attrs dicts
        self.canonical = None
        self.jsonld = []
        self._in_jsonld = False
        self._buf = ""

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if "id" in a:
            self.ids.add(a["id"])
        if tag == "html":
            self.lang = a.get("lang")
        elif tag == "h1":
            self.h1 += 1
        elif tag == "title":
            self._in_title = True
        elif tag == "meta":
            key = a.get("name") or a.get("property")
            if key:
                self.meta[key] = a.get("content", "")
        elif tag == "link":
            if a.get("rel") == "canonical":
                self.canonical = a.get("href")
            if a.get("href"):
                self.links.append(("link", a["href"]))
        elif tag == "a" and a.get("href"):
            self.links.append(("a", a["href"]))
        elif tag in ("img", "source", "script") and (a.get("src") or a.get("srcset")):
            self.links.append((tag, (a.get("src") or a.get("srcset")).split()[0]))
            if tag == "img":
                self.imgs.append(a)
        elif tag == "img":
            self.imgs.append(a)
        if tag == "script" and a.get("type") == "application/ld+json":
            self._in_jsonld = True
            self._buf = ""

    def handle_endtag(self, tag):
        if tag == "title":
            self._in_title = False
        if tag == "script" and self._in_jsonld:
            self.jsonld.append(self._buf)
            self._in_jsonld = False

    def handle_data(self, data):
        if self._in_title:
            self.title += data
        if self._in_jsonld:
            self._buf += data


def parse(path):
    p = Page()
    with open(path, encoding="utf-8") as f:
        p.feed(f.read())
    return p


def main():
    pages = sorted(f for f in os.listdir(ROOT) if f.endswith(".html"))
    for sub in ("blog", "apt"):
        d = os.path.join(ROOT, sub)
        if os.path.isdir(d):
            pages += sorted(f"{sub}/{f}" for f in os.listdir(d) if f.endswith(".html"))
    parsed = {f: parse(os.path.join(ROOT, f)) for f in pages}
    errors = []

    def err(page, msg):
        errors.append(f"{page}: {msg}")

    for name, p in parsed.items():
        if not p.lang:
            err(name, "missing <html lang>")
        if p.h1 != 1:
            err(name, f"expected one <h1>, found {p.h1}")
        t = p.title.strip()
        if not 10 <= len(t) <= 70:
            err(name, f"title length {len(t)} (want 10-70): {t!r}")
        if p.meta.get("robots") != "noindex":
            d = p.meta.get("description", "")
            if not 70 <= len(d) <= 170:
                err(name, f"meta description length {len(d)} (want 70-170)")
            want = SITE + "/" + (name[:-len("index.html")] if name.endswith("index.html") else name)
            if p.canonical != want:
                err(name, f"canonical is {p.canonical!r}, want {want!r}")
            for k in ("og:title", "og:description", "og:image", "og:image:alt", "og:url", "twitter:card"):
                if not p.meta.get(k):
                    err(name, f"missing meta {k}")
            if not p.jsonld:
                err(name, "missing JSON-LD")
        for img in p.imgs:
            if "alt" not in img:
                err(name, f"<img src={img.get('src')!r}> has no alt")
            if not (img.get("width") and img.get("height")):
                err(name, f"<img src={img.get('src')!r}> has no width/height")
        for block in p.jsonld:
            try:
                json.loads(block)
            except ValueError as e:
                err(name, f"JSON-LD does not parse: {e}")
        for tag, href in p.links:
            u = urlparse(href)
            if u.scheme in ("http", "https", "mailto", "data"):
                continue
            path, frag = u.path, u.fragment
            target = name if not path else path.lstrip("/")
            if path and (not target or target.endswith("/")):
                target += "index.html"   # "/" and "dir/" serve their index.html
            if path and not os.path.exists(os.path.join(ROOT, target)):
                err(name, f"<{tag}> points to missing file {href!r}")
                continue
            if frag:
                tp = parsed.get(target if target.endswith(".html") else name)
                if tp is None or frag not in tp.ids:
                    err(name, f"<{tag}> points to missing anchor {href!r}")

    idx = parsed.get("index.html")
    if idx:
        img = idx.meta.get("og:image", "")
        if img.startswith(SITE) and not os.path.exists(os.path.join(ROOT, img[len(SITE):].lstrip("/"))):
            err("index.html", f"og:image file missing: {img}")

    for f in ("robots.txt", "sitemap.xml", "favicon.ico", "site.webmanifest", "404.html"):
        if not os.path.exists(os.path.join(ROOT, f)):
            errors.append(f"missing {f}")

    for e in errors:
        print("FAIL ", e)
    print(f"lint: {len(pages)} pages, {len(errors)} problems")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
