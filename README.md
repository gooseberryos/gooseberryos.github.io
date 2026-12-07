# gooseberryos.github.io

The home page of Gooseberry OS: plain HTML and CSS, a little JavaScript for the theme toggle
and the mobile menu, and self-hosted fonts. No framework, no trackers, no cookies.

## Work on it

```sh
../gooseberry-artwork/build.sh      # regenerate brand assets (logo, favicons, social card)
scripts/sync-assets.sh              # copy them into assets/img and favicon.ico
python3 -m http.server 8765 --bind 127.0.0.1   # preview at http://127.0.0.1:8765/
tests/check.sh                      # run the checks
```

## Checks

`tests/check.sh` runs:

- `tests/lint.py`: one `h1`, title and description lengths, canonical URL, Open Graph, JSON-LD,
  `alt`, `width` and `height` on images, local files and `#anchors` exist
- horizontal overflow at 320, 360, 768, 1280 and 1920 px
- screenshots at 360, 768, 1280 and 1920 px in light and dark (`reports/shots/`)
- the Nu HTML Checker, when `tests/vendor/vnu.jar` exists
- Lighthouse on mobile and desktop, each category at least 95, when `npx` exists

GitHub Actions (`.github/workflows/site.yml`) runs everything with `STRICT=1`, so a missing tool
fails the run, and publishes to GitHub Pages only when all checks pass. In the repository
settings, set Pages → Source to "GitHub Actions".

## Facts on the page

Every number and every "works today" item must come from the automated VM tests in
`gooseberry-tests`. Mark anything else as planned.
