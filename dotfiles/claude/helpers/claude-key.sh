#!/usr/bin/env bash
# Switch the active Claude OAuth account: one file per account, only the active one's export line uncommented.
set -euo pipefail

dir=${CLAUDE_KEY_DIR:-/persist/secrets/claude_api}
line='CLAUDE_CODE_OAUTH_TOKEN='

keys=()
# Editor backups (osc~) are skipped so an old copy never gets sourced or toggled.
[[ -d $dir ]] && for f in "$dir"/*; do [[ -f $f && $f != *~ ]] && keys+=("${f##*/}"); done
if (( ${#keys[@]} == 0 )); then
  echo "no keys in $dir" >&2
  exit 1
fi

list() {
  local k any=0
  for k in "${keys[@]}"; do
    if grep -q "^[[:space:]]*export $line" "$dir/$k"; then echo "* $k"; any=1; else echo "  $k"; fi
  done
  (( any )) || echo "* none"
}

deactivate_all() {
  local k
  for k in "${keys[@]}"; do
    sed -i "s/^[[:space:]]*export $line/# export $line/" "$dir/$k"
  done
}

if (( $# == 0 )) || [[ -z $1 ]]; then
  list
  exit 0
fi

want=$1
if [[ $want == */* || $want == .* ]]; then
  echo "invalid key name" >&2
  exit 1
fi

# "none" is reserved: no token is exported, so claude falls back to its own /login credentials.
if [[ ${want,,} == none ]]; then
  deactivate_all
  if [[ -n ${CLAUDECODE:-} ]]; then : > "$dir/.switched"; fi
  echo "switched to none"
  exit 0
fi

name=
matches=()
for k in "${keys[@]}"; do
  [[ $k == "$want" ]] && name=$k
  [[ ${k,,} == "${want,,}" ]] && matches+=("$k")
done
if [[ -z $name ]] && (( ${#matches[@]} > 1 )); then
  echo "ambiguous key name $want: ${matches[*]}" >&2
  exit 1
fi
[[ -z $name ]] && (( ${#matches[@]} == 1 )) && name=${matches[0]}
if [[ -z $name ]]; then
  { echo "no key named $want"; list; } >&2
  exit 1
fi

if ! grep -q "^[[:space:]]*#\?[[:space:]]*export $line" "$dir/$name"; then
  echo "$name has no CLAUDE_CODE_OAUTH_TOKEN line" >&2
  exit 1
fi

deactivate_all
sed -i "s/^[[:space:]]*#[[:space:]]*export $line/export $line/" "$dir/$name"
# Marker for the zsh claude() wrapper: relaunch with -c once this session exits.
if [[ -n ${CLAUDECODE:-} ]]; then : > "$dir/.switched"; fi
echo "switched to $name"
