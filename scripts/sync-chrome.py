#!/usr/bin/env python3
"""Copy the header and footer of index.html into the other pages.

  scripts/sync-chrome.py

index.html holds the site's header (navigation) and footer. Each other
page (blog/*.html, 404.html, hardware.html) gets the same two blocks, with in-page links
("#download") made absolute ("/#download") and aria-current on the menu
entry of the page. test-results.html is written by gooseberry-tests'
publish-results.py, which does the same itself.
"""
import glob
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HEADER = re.compile(r"  <header class=\"site-header\">.*?</header>\n", re.S)
FOOTER = re.compile(r"  <footer class=\"site-footer\">.*?</footer>\n", re.S)


def main():
    with open(os.path.join(ROOT, "index.html"), encoding="utf-8") as f:
        idx = f.read()
    header = HEADER.search(idx).group(0).replace('href="#', 'href="/#')
    footer = FOOTER.search(idx).group(0).replace('href="#', 'href="/#')
    pages = sorted(glob.glob(os.path.join(ROOT, "blog", "*.html"))) + [os.path.join(ROOT, p) for p in ("404.html", "hardware.html")]
    for page in pages:
        with open(page, encoding="utf-8") as f:
            text = f.read()
        h = header
        if os.sep + "blog" + os.sep in page:
            h = h.replace('<a href="/blog/">', '<a href="/blog/" aria-current="page">')
        new, n1 = HEADER.subn(lambda m: h, text, count=1)
        new, n2 = FOOTER.subn(lambda m: footer, new, count=1)
        if not (n1 and n2):
            print(f"skipped {os.path.relpath(page, ROOT)}: no header or footer block")
            continue
        if new != text:
            with open(page, "w", encoding="utf-8") as f:
                f.write(new)
            print(f"updated {os.path.relpath(page, ROOT)}")


if __name__ == "__main__":
    main()
