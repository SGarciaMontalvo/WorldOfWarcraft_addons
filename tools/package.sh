#!/usr/bin/env bash
# Package one addon folder into a zip that Sergio can copy by hand into the
# WoW client on his gaming PC.
#
#   tools/package.sh addons/FelWatch
#
# Output: dist/<AddonName>-<version>.zip
#
# WoW: Forever ships as the "wow_classic_beta" product, so the addon goes to:
#   World of Warcraft\_classic_beta_\Interface\AddOns\<AddonName>\
#
# Inside the zip the folder is kept, so unzipping straight into Interface\AddOns
# lands the addon in the right place.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

addon_dir="${1:-}"
if [[ -z "$addon_dir" ]]; then
  echo "usage: tools/package.sh addons/<AddonName>" >&2
  exit 2
fi

if [[ ! -d "$addon_dir" ]]; then
  echo "not a directory: $addon_dir" >&2
  exit 2
fi

addon_name="$(basename "$addon_dir")"
toc="$addon_dir/$addon_name.toc"
if [[ ! -f "$toc" ]]; then
  echo "missing $toc (the .toc file must be named after the addon folder)" >&2
  exit 2
fi

version="$(sed -n 's/^## Version:[[:space:]]*//p' "$toc" | head -1)"
version="${version:-0.0.0}"

interface="$(sed -n 's/^## Interface:[[:space:]]*//p' "$toc" | head -1)"

mkdir -p dist
out="dist/${addon_name}-${version}.zip"
rm -f "$out"

# -r keeps the addon folder as the top level entry.
zip -r -q "$out" "$addon_dir" -x '*/.git/*' '*/.DS_Store'

echo "packaged $out"
echo "  interface: ${interface:-<unset>}  version: ${version}"
echo "  copy to:   World of Warcraft\\_classic_beta_\\Interface\\AddOns\\"
echo "  then in game: /reload (or log out and back in to pick up a new folder)"
