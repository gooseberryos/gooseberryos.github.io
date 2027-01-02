#!/bin/sh
# Website checks. Runs locally and in GitHub Actions.
#   tests/check.sh            all checks that the machine has tools for
#   STRICT=1 tests/check.sh   fail when an optional tool (vnu, lighthouse) is missing (CI)
# Results and screenshots go to reports/ (ignored by git).
set -eu
cd "$(dirname "$0")/.."
PORT="${PORT:-8765}"
URL="http://127.0.0.1:$PORT"
OUT=reports
CHROME="${CHROME:-$(command -v google-chrome || command -v chromium || command -v chromium-browser)}"
rm -rf "$OUT"; mkdir -p "$OUT/shots"
fail=0

echo "== build pages from src/"
python3 scripts/build.py

started=""
if ! curl -fs "$URL/" >/dev/null 2>&1; then
	python3 -m http.server "$PORT" --bind 127.0.0.1 >/dev/null 2>&1 &
	started=$!
	trap '[ -n "$started" ] && kill "$started"' EXIT
	sleep 1
fi

echo "== static lint"
python3 tests/lint.py || fail=1

echo "== no horizontal overflow, screenshots (light and dark)"
for w in 320 360 768 1280 1920; do
	r=$("$CHROME" --headless=new --disable-gpu --virtual-time-budget=4000 --dump-dom \
		"$URL/tests/overflow.html#$w" 2>/dev/null | grep -o 'RESULT width=[0-9]* scroll=[0-9]*' || true)
	sw=${r##*scroll=}
	if [ -n "$r" ] && [ "$sw" -le "$w" ]; then echo "PASS  $w px: no overflow"
	else echo "FAIL  $w px: page wider than viewport ($r)"; fail=1; fi
done
for w in 360 768 1280 1920; do
	for scheme in light dark; do
		pref=1; [ "$scheme" = dark ] && pref=0
		"$CHROME" --headless=new --disable-gpu --hide-scrollbars --window-size="$w,1000" \
			--blink-settings=preferredColorScheme=$pref \
			--screenshot="$OUT/shots/home-$w-$scheme.png" "$URL/" >/dev/null 2>&1
	done
done
echo "PASS  screenshots in $OUT/shots"

echo "== HTML validation (vnu)"
VNU="${VNU:-tests/vendor/vnu.jar}"
if [ -f "$VNU" ] && command -v java >/dev/null; then
	if java -jar "$VNU" --errors-only --skip-non-html *.html blog/*.html apt/*.html; then echo "PASS  vnu"
	else echo "FAIL  vnu"; fail=1; fi
elif [ "${STRICT:-0}" = 1 ]; then echo "FAIL  vnu.jar missing"; fail=1
else echo "SKIP  vnu.jar not present (runs in CI)"; fi

echo "== Lighthouse (performance, accessibility, best practices, SEO >= 95)"
if command -v npx >/dev/null; then
	for preset in mobile desktop; do
		flag=""; [ "$preset" = desktop ] && flag="--preset=desktop"
		CHROME_PATH="$CHROME" npx --yes lighthouse@12 "$URL/" $flag --quiet --chrome-flags="--headless=new" \
			--output=json --output-path="$OUT/lighthouse-$preset.json" >/dev/null 2>&1 || true
		if [ -f "$OUT/lighthouse-$preset.json" ]; then
			python3 - "$OUT/lighthouse-$preset.json" "$preset" <<'EOF' || fail=1
import json, sys
r = json.load(open(sys.argv[1]))
bad = 0
for k, c in r["categories"].items():
    s = round((c["score"] or 0) * 100)
    ok = s >= 95
    bad |= not ok
    print(("PASS " if ok else "FAIL ") + f" {sys.argv[2]} {c['title']}: {s}")
sys.exit(1 if bad else 0)
EOF
		else echo "FAIL  lighthouse $preset did not run"; fail=1; fi
	done
elif [ "${STRICT:-0}" = 1 ]; then echo "FAIL  npx missing"; fail=1
else echo "SKIP  npx not available (runs in CI)"; fi

[ "$fail" = 0 ] && echo "ALL CHECKS PASSED" || echo "SOME CHECKS FAILED"
exit "$fail"
