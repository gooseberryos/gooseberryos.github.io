#!/bin/sh
# Copies the generated brand assets from ../gooseberry-artwork/build/web into the site.
# Run ../gooseberry-artwork/build.sh first.
set -eu
cd "$(dirname "$0")/.."
SRC=../gooseberry-artwork/build/web
[ -d "$SRC" ] || { echo "missing $SRC: run gooseberry-artwork/build.sh" >&2; exit 1; }
cp "$SRC/favicon.ico" ./favicon.ico
for f in favicon.svg logo.svg apple-touch-icon.png icon-192.png icon-512.png social.png social.webp; do
	cp "$SRC/$f" "assets/img/$f"
done
echo "assets synced from $SRC"
