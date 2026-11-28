#!/usr/bin/env bash
# clipboard.sh against stubbed cliphist/magick/wl-copy/wtype; needs neither Wayland nor Quickshell.
set -uo pipefail

DIR="$(cd "$(dirname "$0")/.." && pwd)"
HELPER="$DIR/clipboard.sh"
fails=0
check() { if [ "$2" = "$3" ]; then echo "  ok: $1"; else
  echo "  FAIL: $1 (expected '$2', got '$3')"; fails=$((fails+1)); fi }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
FIX="$WORK/fix"
export FIX

stub() { # stub <path> <body...>
  local path="$1"; shift
  { printf '#!/usr/bin/env bash\n'; printf '%s\n' "$@"; } > "$path"
  chmod +x "$path"
}

stub "$WORK/cliphist" \
  'case "$1" in' \
  '  list)   cat "$FIX/list" ;;' \
  '  decode) id="${2:-$(cut -f1)}"; cat "$FIX/decode_$id" ;;' \
  '  delete) line="$(cat)"; printf "%s\n" "$line" >> "$FIX/deleted"; grep -v "^${line%%$(printf "\t")*}$(printf "\t")" "$FIX/list" > "$FIX/list.new"; mv "$FIX/list.new" "$FIX/list" ;;' \
  '  wipe)   echo wipe >> "$FIX/log"; : > "$FIX/list" ;;' \
  '  store)  cat > "$FIX/stored"; echo store >> "$FIX/log" ;;' \
  'esac'

# Thumbnailer: succeeds only for input that looks like an image.
stub "$WORK/magick" \
  'echo call >> "$FIX/magick_calls"' \
  'out="${@: -1}"; out="${out#png:}"' \
  'data="$(cat)"' \
  'case "$data" in *PNGDATA*) printf %s "$data" > "$out" ;; *) exit 1 ;; esac'

stub "$WORK/wl-copy" 'cat > "$FIX/copied"'
stub "$WORK/wtype"   'printf "%s\n" "$*" >> "$FIX/wtype_log"'

export CP_CLIPHIST="$WORK/cliphist" CP_MAGICK="$WORK/magick"
export CP_WLCOPY="$WORK/wl-copy" CP_WTYPE="$WORK/wtype"
export CP_PASTE_DELAY=0

new_fixture() {
  rm -rf "$FIX" "$WORK/cache" "$WORK/data"; mkdir -p "$FIX"
  export CP_CACHE_DIR="$WORK/cache" CP_DATA_DIR="$WORK/data"
  printf '3\t[[ binary data 12 KiB png 800x600 ]]\n2\tline one  two\n1\t[[ binary data 3 KiB png 1x1 ]]\n' > "$FIX/list"
  printf 'PNGDATA3' > "$FIX/decode_3"
  printf 'line one \n\ttwo\n' > "$FIX/decode_2"
  printf 'garbage' > "$FIX/decode_1"
  : > "$FIX/magick_calls"
}
run() { bash "$HELPER" "$@"; }

echo "== list =="
new_fixture
out="$(run list)"
check "three entries"        "3,2,1" "$(jq -r '[.[].id]|join(",")' <<<"$out")"
check "image kind"           "image" "$(jq -r '.[0].kind' <<<"$out")"
thumb="$(jq -r '.[0].thumb' <<<"$out")"
check "thumb is a file"      "1" "$([ -s "$thumb" ] && echo 1 || echo 0)"
check "thumb under cache"    "$WORK/cache" "$(dirname "$thumb")"
check "text kind"            "text" "$(jq -r '.[1].kind' <<<"$out")"
check "text snippet"         "line one  two" "$(jq -r '.[1].text' <<<"$out")"
check "text has no thumb"    "" "$(jq -r '.[1].thumb' <<<"$out")"
check "not pinned"           "false" "$(jq -r '.[1].pinned' <<<"$out")"

echo "== corrupt image falls back to text =="
check "corrupt kind"         "text" "$(jq -r '.[2].kind' <<<"$out")"
check "corrupt no thumb"     "" "$(jq -r '.[2].thumb' <<<"$out")"
check "corrupt keeps label"  "[[ binary data 3 KiB png 1x1 ]]" "$(jq -r '.[2].text' <<<"$out")"

echo "== empty history =="
new_fixture; : > "$FIX/list"
check "empty list"           "[]" "$(run list | jq -c .)"

echo "== thumbnail cache =="
new_fixture
run list >/dev/null
n1="$(grep -c call "$FIX/magick_calls")"
run list >/dev/null
n2="$(grep -c call "$FIX/magick_calls")"
check "only the undecodable entry is retried" "1" "$((n2 - n1))"
mkdir -p "$WORK/cache"; printf x > "$WORK/cache/999.png"
run list >/dev/null
check "stale thumb pruned"   "0" "$([ -e "$WORK/cache/999.png" ] && echo 1 || echo 0)"
check "live thumb kept"      "1" "$([ -e "$WORK/cache/3.png" ] && echo 1 || echo 0)"

echo "== delete and clear =="
new_fixture
run delete 2
check "delete sends the line" "2	line one  two" "$(cat "$FIX/deleted")"
check "delete unknown id fails" "1" "$(run delete 9999 >/dev/null 2>&1; echo $?)"
run clear
check "clear wipes history"  "wipe" "$(cat "$FIX/log")"

echo "== pin =="
new_fixture
run pin 2
out="$(run list)"
check "pin listed first"      "true" "$(jq -r '.[0].pinned' <<<"$out")"
check "pin id prefix"         "p:" "$(jq -r '.[0].id' <<<"$out" | cut -c1-2)"
check "pin text normalised"   "line one two" "$(jq -r '.[0].text' <<<"$out")"
check "pin kind text"         "text" "$(jq -r '.[0].kind' <<<"$out")"
check "pin removed from history" "3,1" "$(jq -r '[.[] | select(.pinned | not) | .id] | join(",")' <<<"$out")"
check "pin dir mode"          "700" "$(stat -c %a "$WORK/data/pins")"
check "pin file mode"         "600" "$(stat -c %a "$WORK"/data/pins/*.text)"
check "pin is one atomic file" "1" "$(ls "$WORK/data/pins" | wc -l)"
run pin 3
out="$(run list)"
check "newest pin first"      "image" "$(jq -r '.[0].kind' <<<"$out")"
check "pinned image thumb"    "1" "$([ -s "$(jq -r '.[0].thumb' <<<"$out")" ] && echo 1 || echo 0)"
check "older pin second"      "text" "$(jq -r '.[1].kind' <<<"$out")"

echo "== long text pin =="
new_fixture
printf '5\t%s\n' "start" >> "$FIX/list"
{ for i in $(seq 1 300); do printf 'word%s\t\n  ' "$i"; done; } > "$FIX/decode_5"
run pin 5
t="$(run list | jq -r '.[0].text')"
check "long text one line"    "0" "$(printf '%s' "$t" | grep -c "[[:cntrl:]]")"
check "long text capped"      "1" "$([ "${#t}" -le 200 ] && echo 1 || echo 0)"

echo "== clear keeps pins =="
new_fixture
run pin 2
run clear
out="$(run list)"
check "pin survives clear"    "1" "$(jq 'length' <<<"$out")"
check "survivor is the pin"   "true" "$(jq -r '.[0].pinned' <<<"$out")"

echo "== unpin =="
new_fixture
run pin 2
pid="$(run list | jq -r '.[0].id')"
run unpin "$pid"
check "unpin restores bytes"  "0" "$(cmp -s "$FIX/stored" "$FIX/decode_2"; echo $?)"
check "pin gone"              "0" "$(run list | jq '[.[] | select(.pinned)] | length')"
check "unpin rejects traversal" "1" "$(run unpin 'p:../../x' >/dev/null 2>&1; echo $?)"

echo "== select and paste =="
new_fixture
CP_WINDOW_CLASS=firefox run select 2
check "copies the entry"      "0" "$(cmp -s "$FIX/copied" "$FIX/decode_2"; echo $?)"
check "ctrl+v for apps"       "-M ctrl -k v -m ctrl" "$(cat "$FIX/wtype_log")"
for cls in kitty foot Alacritty; do
  rm -f "$FIX/wtype_log"; CP_WINDOW_CLASS=$cls run select 2
  check "ctrl+shift+v for $cls" "-M ctrl -M shift -k v -m shift -m ctrl" "$(cat "$FIX/wtype_log")"
done
rm -f "$FIX/wtype_log"; CP_WINDOW_CLASS= run select 2
check "empty class pastes ctrl+v" "-M ctrl -k v -m ctrl" "$(cat "$FIX/wtype_log")"
rm -f "$FIX/wtype_log"; CP_WINDOW_CLASS=firefox CP_PASTE=0 run select 2
check "CP_PASTE=0 skips paste" "0" "$([ -e "$FIX/wtype_log" ] && echo 1 || echo 0)"
rm -f "$FIX/copied"
run pin 2
pid="$(run list | jq -r '.[0].id')"
CP_WINDOW_CLASS=firefox run select "$pid"
check "selects a pin"         "0" "$(cmp -s "$FIX/copied" "$FIX/decode_2"; echo $?)"
rm -f "$FIX/wtype_log" "$FIX/copied"
check "unknown id fails"      "1" "$(CP_WINDOW_CLASS=firefox run select 9999 >/dev/null 2>&1; echo $?)"
check "unknown id pastes nothing" "0" "$([ -e "$FIX/wtype_log" ] && echo 1 || echo 0)"

echo "== delete a pin =="
new_fixture
run pin 2
pid="$(run list | jq -r '.[0].id')"
run delete "$pid"
check "pin gone after delete" "0" "$(run list | jq '[.[] | select(.pinned)] | length')"
check "pin files removed"     "0" "$(ls "$WORK/data/pins" | wc -l)"
check "delete unknown pin fails" "1" "$(run delete p:1-abc >/dev/null 2>&1; echo $?)"

echo "== cache privacy =="
new_fixture
run list >/dev/null
check "cache dir mode"        "700" "$(stat -c %a "$WORK/cache")"
check "thumb mode"            "600" "$(stat -c %a "$WORK/cache/3.png")"

if [ "$fails" -eq 0 ]; then echo "ALL PASS"; exit 0; else echo "FAILURES=$fails"; exit 1; fi
