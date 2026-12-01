#!/usr/bin/env bash
# Package one addon folder into a zip that Sergio can copy by hand into the
# WoW client on his gaming PC.
#
#   tools/package.sh addons/BetterBagsForever
#
# Output: dist/<AddonName>-<version>.zip
#
# WoW: Forever ships in two distributions, and the same build works in both:
#   World of Warcraft\_forever_\Interface\AddOns\<AddonName>\        (wowf)
#   World of Warcraft\_classic_beta_\Interface\AddOns\<AddonName>\   (beta)
#
# Inside the zip the folder is kept, so unzipping straight into Interface\AddOns
# lands the addon in the right place. The specs stay out of the archive: they
# run here, the client never loads them, and they are most of the download.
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

version="$(sed -n 's/^## Version:[[:space:]]*//p' "$toc" | head -1 | tr -d '\r' | sed 's/[[:space:]]*$//')"
version="${version:-0.0.0}"

interface="$(sed -n 's/^## Interface:[[:space:]]*//p' "$toc" | head -1)"

mkdir -p dist
out="dist/${addon_name}-${version}.zip"
rm -f "$out"
out_abs="$repo_root/$out"

parent_dir="$(dirname "$addon_dir")"
addon_base="$(basename "$addon_dir")"

if command -v zip >/dev/null 2>&1; then
  # The archive is built from the parent folder, so the addon folder is the
  # top level entry of the zip and unzipping it straight into Interface\AddOns
  # lands the addon where the client looks for it.
  (cd "$parent_dir" && zip -r -q "$out_abs" "$addon_base" \
    -x '*/test/*' '*/test/' '*/.git/*' '*/.DS_Store' '*/.ruff_cache/*' \
    '*/__pycache__/*' '*/__pycache__/')
else
  # Same archive without the zip binary, for the machines that only have
  # python3.
  python3 - "$out_abs" "$parent_dir" "$addon_base" <<'PY'
import os
import sys
import zipfile

out, parent, base = sys.argv[1], sys.argv[2], sys.argv[3]
skipped = {".git", ".ruff_cache", "__pycache__", "test"}

with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as archive:
    for current, dirs, files in os.walk(os.path.join(parent, base)):
        dirs[:] = [name for name in dirs if name not in skipped]
        for name in sorted(files):
            if name == ".DS_Store":
                continue
            path = os.path.join(current, name)
            archive.write(path, os.path.relpath(path, parent))
PY
fi

echo "packaged $out"
echo "  interface: ${interface:-<unset>}  version: ${version}"
echo "  copy to:   World of Warcraft\\_forever_\\Interface\\AddOns\\      (wowf)"
echo "             World of Warcraft\\_classic_beta_\\Interface\\AddOns\\ (beta)"
echo "  then in game: /reload (or log out and back in to pick up a new folder)"
