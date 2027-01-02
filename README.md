# gooseberryos.github.io

Served at <https://gooseberryos.org> (custom domain; gooseberryos.github.io redirects there).

The home page of Gooseberry OS: plain HTML and CSS, a little JavaScript for the theme toggle
and the mobile menu, and self-hosted fonts. No framework. Google Analytics (GA4) is loaded
on every page via `assets/js/analytics.js`.

## Work on it

All pages are generated from `src/pages/*.html` by
`scripts/build.py`, which stitches in the shared bits from `src/includes/` (the Google tag,
icon/font/CSS links, the header and the footer) wherever a page has an
`<!-- include:name --> ` marker. **Edit the files under `src/`, not the generated HTML at the
repository root** — the next build overwrites the root files from `src/`.

```sh
../gooseberry-artwork/build.sh      # regenerate brand assets (logo, favicons, social card)
scripts/sync-assets.sh              # copy them into assets/img and favicon.ico
python3 scripts/build.py            # regenerate the pages from src/
python3 -m http.server 8765 --bind 127.0.0.1   # preview at http://127.0.0.1:8765/
tests/check.sh                      # build, then run the checks
```

## Checks

`tests/check.sh` runs `scripts/build.py` first, then:

- `tests/lint.py`: one `h1`, title and description lengths, canonical URL, Open Graph, JSON-LD,
  `alt`, `width` and `height` on images, local files and `#anchors` exist
- horizontal overflow at 320, 360, 768, 1280 and 1920 px
- screenshots at 360, 768, 1280 and 1920 px in light and dark (`reports/shots/`)
- the Nu HTML Checker, when `tests/vendor/vnu.jar` exists
- Lighthouse on mobile and desktop, each category at least 95, when `npx` exists
  (mobile runs three times; the run with the middle speed score counts)

GitHub Actions (`.github/workflows/site.yml`) runs everything with `STRICT=1`, so a missing tool
fails the run, and publishes to GitHub Pages only when all checks pass. In the repository
settings, set Pages → Source to "GitHub Actions".

## Facts on the page

Every number and every "works today" item must come from the automated VM tests in
`gooseberry-tests`. Mark anything else as planned.

## apt repository

`apt/` is the signed apt repository for Debian 13 (suite `trixie`, component `main`, amd64),
served at <https://gooseberryos.org/apt>. Rebuild it from the newest tested packages of
`../cocon/dist` and `../gooseberry-desktop/dist`:

```sh
scripts/build-apt-repo.sh
```

The signing key (`apt/gooseberry-archive-keyring.asc`, fingerprint
`1199C23AD5B78F8053907EA091F50419C0C58D3F`) lives in `../apt-signing`, outside every git
repository. Never commit the private key. Before publishing, install from the repository in a VM:

```sh
python3 -m http.server 8931 --bind 127.0.0.1 &      # in this directory
APT_REPO=http://10.0.2.2:8931/apt ../gooseberry-tests/run.sh --desktop
```
