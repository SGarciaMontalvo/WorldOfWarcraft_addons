#!/usr/bin/env bash
# Fail unless a release tag matches the version the addon declares in its .toc.
#
#   tools/check_release.sh addons/PriestGuide PriestGuide-v0.1.0
#
# A tag whose version does not match the .toc would publish a zip named after a
# version the client never sees, so the release stops here instead.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

addon_dir="${1:-}"
tag="${2:-}"
if [[ -z "$addon_dir" || -z "$tag" ]]; then
  echo "usage: tools/check_release.sh addons/<AddonName> <AddonName>-v<version>" >&2
  exit 2
fi

addon_name="$(basename "$addon_dir")"
toc="$addon_dir/$addon_name.toc"
if [[ ! -f "$toc" ]]; then
  echo "missing $toc" >&2
  exit 2
fi

declared="$(sed -n 's/^## Version:[[:space:]]*//p' "$toc" | head -1 | tr -d '\r' | sed 's/[[:space:]]*$//')"
expected="${addon_name}-v${declared}"

if [[ "$tag" != "$expected" ]]; then
  echo "tag and version do not match" >&2
  echo "  tag:      $tag" >&2
  echo "  expected: $expected" >&2
  echo "  source:   ## Version: ${declared} in $toc" >&2
  echo "bump ## Version in the .toc, commit it, and tag again" >&2
  exit 1
fi

echo "ok: $tag matches $toc"
