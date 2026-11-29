#!/usr/bin/env bash
# Headless QML tests with the CP_TEST_* fixtures they read. shell_test.sh is separate: it needs a live Wayland session.
set -uo pipefail

DIR="$(cd "$(dirname "$0")/.." && pwd)"   # clipboard-panel/ (config root)

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

fails=0
results=()

stub() { # stub <path> <body...>
  local path="$1"; shift
  { printf '#!/usr/bin/env bash\n'; printf '%s\n' "$@"; } > "$path"
  chmod +x "$path"
}

cat > "$WORK/scheme_good.json" <<'JSON'
{"colours": {
  "background": "131317",
  "surface": "131317",
  "surfaceContainer": "201f23",
  "onSurface": "e5e1e7",
  "outline": "918f9a",
  "primary": "c2c1ff",
  "onPrimary": "010203",
  "tertiary": "040506",
  "surfaceContainerHigh": "070809",
  "surfaceContainerHighest": "0a0b0c",
  "onSurfaceVariant": "0d0e0f",
  "outlineVariant": "101112"
}}
JSON
echo '{"notColours": true}' > "$WORK/scheme_nokey.json"
echo '{"colours": {"background": "010203"}}' > "$WORK/scheme_partial.json"

: > "$WORK/log"
stub "$WORK/stub_ok.sh" \
  'if [ "$1" = list ]; then echo list >> "$CP_TEST_LOG"' \
  '  echo '"'"'[{"id":"p:a","kind":"text","pinned":true,"text":"x","thumb":""},{"id":"2","kind":"image","pinned":false,"text":"i","thumb":"/tmp/t.png"}]'"'"'' \
  'else echo "$*" >> "$CP_TEST_LOG"; fi'
stub "$WORK/stub_empty.sh" 'echo "[]"'
stub "$WORK/stub_junk.sh"  'echo "not json {"'

run_test() { # run_test <label> <qml file> <timeout seconds>
  local label="$1" qml="$2" secs="$3"
  echo "=== $label ==="
  local out rc
  out="$(QT_QPA_PLATFORM=offscreen timeout "$secs" quickshell -p "$DIR/$qml" 2>&1)"
  rc=$?
  echo "$out" | sed 's/^/  /'
  if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q 'ALL PASS'; then
    echo "--- $label: PASS ---"; results+=("PASS $label")
  else
    echo "--- $label: FAIL (exit=$rc) ---"; results+=("FAIL $label"); fails=$((fails+1))
  fi
  echo
}

export CP_TEST_SCHEME="$WORK/scheme_good.json"
export CP_TEST_NOKEY="$WORK/scheme_nokey.json"
export CP_TEST_PARTIAL="$WORK/scheme_partial.json"
run_test "theme_test.qml" "theme_test.qml" 15

run_test "card_test.qml" "card_test.qml" 15
run_test "input_test.qml" "input_test.qml" 15

export CP_TEST_STUB="$WORK/stub_ok.sh" CP_TEST_EMPTY="$WORK/stub_empty.sh" CP_TEST_JUNK="$WORK/stub_junk.sh"
export CP_TEST_LOG="$WORK/log"
run_test "store_test.qml" "store_test.qml" 20

# Back-to-back reloads coalesce into one rerun; each action runs in order and is followed by a reload.
expected_log=$'list\nlist\nlist\npin 2\nlist\nunpin p:a\ndelete 2\nclear\nlist'
if [ "$(cat "$WORK/log")" = "$expected_log" ]; then
  echo "--- store action log: PASS ---"; results+=("PASS store action log")
else
  echo "--- store action log: FAIL ---"; sed 's/^/  /' "$WORK/log"
  results+=("FAIL store action log"); fails=$((fails+1))
fi
echo

echo "==================================="
for r in "${results[@]}"; do echo "$r"; done
if [ "$fails" -eq 0 ]; then echo "ALL SUITES PASS"; exit 0; else echo "SUITE FAILURES=$fails"; exit 1; fi
