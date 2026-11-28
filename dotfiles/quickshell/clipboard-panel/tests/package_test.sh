#!/usr/bin/env bash
set -uo pipefail
fails=0
check() { if [ "$2" = "$3" ]; then echo "  ok: $1"; else
  echo "  FAIL: $1 (expected '$2', got '$3')"; fails=$((fails+1)); fi }

out="$(nix build --no-link --print-out-paths \
  "path:/persist/nixos-config#nixosConfigurations.laptop.pkgs.clipboard-panel" 2>/dev/null | head -1)"
check "package builds" "1" "$([ -n "$out" ] && echo 1 || echo 0)"
check "binary exists"  "1" "$([ -x "$out/bin/clipboard-panel" ] && echo 1 || echo 0)"
for word in quickshell wtype CP_WINDOW_CLASS; do
  check "wrapper mentions $word" "1" "$(grep -q "$word" "$out/bin/clipboard-panel" 2>/dev/null && echo 1 || echo 0)"
done

if [ "$fails" -eq 0 ]; then echo "ALL PASS"; exit 0; else echo "FAILURES=$fails"; exit 1; fi
