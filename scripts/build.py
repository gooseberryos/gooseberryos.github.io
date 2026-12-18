#!/usr/bin/env python3
"""Build the static pages from src/pages/*.html and src/includes/*.html.

Each page source is a near-complete copy of the final page, with the bits
that are identical across pages (the Google tag, icon/font/css links, the
header and the footer) replaced by one-line include markers:

  <!-- include:analytics -->
  <!-- include:head-icons -->
  <!-- include:head-font -->
  <!-- include:head-css -->
  <!-- include:header home="/" active="blog" -->
  <!-- include:footer -->

`home` is the prefix for the in-page anchor links in the header (the home
page itself uses "", every other page uses "/"). `active` marks which nav
link gets aria-current="page" ("blog", "test-results", or omit for none).

Run it, then diff the rewritten files against what was already committed to
confirm nothing unexpected changed.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC_PAGES = ROOT / "src" / "pages"
SRC_INCLUDES = ROOT / "src" / "includes"

INCLUDE_RE = re.compile(
    r'[ \t]*<!--\s*include:(?P<name>[\w-]+)(?P<attrs>[^>]*)-->[ \t]*\n?'
)
ATTR_RE = re.compile(r'(\w+)="([^"]*)"')


def render_header(attrs):
    home = attrs.get("home", "/")
    active = attrs.get("active", "")
    text = (SRC_INCLUDES / "header.html").read_text()
    text = text.replace("{{HOME}}", home)
    text = text.replace(
        "{{ACTIVE_BLOG}}", ' aria-current="page"' if active == "blog" else ""
    )
    text = text.replace(
        "{{ACTIVE_TESTS}}",
        ' aria-current="page"' if active == "test-results" else "",
    )
    return text


def render_include(name, attrs):
    if name == "header":
        return render_header(attrs)
    path = SRC_INCLUDES / f"{name}.html"
    if not path.exists():
        raise SystemExit(f"Unknown include: {name}")
    return path.read_text()


def build_page(src_path, out_path):
    content = src_path.read_text()

    def repl(match):
        attrs = dict(ATTR_RE.findall(match.group("attrs")))
        return render_include(match.group("name"), attrs)

    out = INCLUDE_RE.sub(repl, content)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(out)
    return out_path


def main():
    if not SRC_PAGES.exists():
        raise SystemExit(f"No {SRC_PAGES}")
    built = []
    for src_path in sorted(SRC_PAGES.rglob("*.html")):
        rel = src_path.relative_to(SRC_PAGES)
        out_path = ROOT / rel
        built.append(build_page(src_path, out_path))
    for p in built:
        print(f"built {p.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
