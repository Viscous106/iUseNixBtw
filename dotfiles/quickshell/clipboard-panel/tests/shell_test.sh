#!/usr/bin/env bash
# E2E: the real shell.qml (exclusive keyboard focus) driven with wtype against a stub helper.
# Needs a live Wayland session and takes the keyboard while it runs.
set -uo pipefail

DIR="$(cd "$(dirname "$0")/.." && pwd)"
fails=0
check() { if [ "$2" = "$3" ]; then echo "  ok: $1"; else
  echo "  FAIL: $1 (expected '$2', got '$3')"; fails=$((fails+1)); fi }

command -v wtype >/dev/null 2>&1 || { echo "SKIP: wtype not available"; exit 0; }
command -v quickshell >/dev/null 2>&1 || { echo "SKIP: quickshell not available"; exit 0; }
[ -n "${WAYLAND_DISPLAY:-}" ] || { echo "SKIP: no WAYLAND_DISPLAY"; exit 0; }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
LOG="$WORK/calls"

cat > "$WORK/clipboard.sh" <<STUB
#!/usr/bin/env bash
if [ "\$1" = list ]; then
  echo '[{"id":"11","kind":"text","pinned":false,"text":"first","thumb":""},{"id":"12","kind":"text","pinned":false,"text":"second","thumb":""}]'
else
  printf '%s\n' "\$*" >> "$LOG"
fi
STUB
chmod +x "$WORK/clipboard.sh"

# run <keys...>: start the panel, type the keys, report whether it exited by itself.
run() {
  : > "$LOG"
  CP_SCRIPT="$WORK/clipboard.sh" quickshell -p "$DIR" >/dev/null 2>&1 &
  local pid=$!
  sleep 2
  wtype "$@"
  sleep 1
  if kill -0 "$pid" 2>/dev/null; then kill "$pid"; echo alive; else echo exited; fi
}

echo "== j, p, Enter: pins then selects the second entry =="
check "panel exits" "exited" "$(run j p -k Return)"
check "pin sent for second entry" "1" "$(grep -c '^pin 12$' "$LOG")"
check "select sent for second entry" "1" "$(grep -c '^select 12$' "$LOG")"

echo "== s, typing, Enter: filters then selects the match =="
check "panel exits" "exited" "$(run s sec -k Return)"
check "select sent for the matching entry" "1" "$(grep -c '^select 12$' "$LOG")"

echo "== Escape closes without selecting =="
check "panel exits" "exited" "$(run -k Escape)"
check "nothing selected" "0" "$(grep -c '^select' "$LOG")"

if [ "$fails" -eq 0 ]; then echo "ALL PASS"; exit 0; else echo "FAILURES=$fails"; exit 1; fi
