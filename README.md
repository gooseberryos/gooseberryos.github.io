# gooseberryos.github.io

Served at <https://gooseberryos.org> (custom domain; gooseberryos.github.io redirects there).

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

## apt repository

`apt/` is the signed apt repository for Debian 13 (suite `trixie`, component `main`, amd64),
served at <https://gooseberryos.github.io/apt>. Rebuild it from the newest tested packages of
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
