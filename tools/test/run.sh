#!/usr/bin/env bash
# Run the addon test suite with the same Lua dialect the WoW client embeds.
#
#   tools/test/run.sh              # runs every addons/*/test/*_spec.lua
#   tools/test/run.sh addons/BetterBagsForever/test/core_spec.lua
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$repo_root"

LUA="${LUA:-lua5.1}"
if ! command -v "$LUA" >/dev/null 2>&1; then
  echo "lua5.1 not found. Install it with: sudo apt-get install -y lua5.1" >&2
  exit 127
fi

if [[ $# -gt 0 ]]; then
  specs=("$@")
else
  specs=()
  for spec in addons/*/test/*_spec.lua; do
    [[ -e "$spec" ]] && specs+=("$spec")
  done
fi

if [[ ${#specs[@]} -eq 0 ]]; then
  echo "no specs found" >&2
  exit 2
fi

"$LUA" tools/test/runner.lua "${specs[@]}"
