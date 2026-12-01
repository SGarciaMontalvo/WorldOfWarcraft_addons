#!/usr/bin/env bash
# Print the release notes of one addon as markdown, built from git history.
#
#   tools/changelog.sh addons/PriestGuide         # since the last tag of that addon
#   tools/changelog.sh addons/PriestGuide --all   # its whole history
#
# The tag scheme is <AddonName>-v<version>, one tag per addon release, so the
# notes list only the commits that touch that addon folder. That is also the
# text the CurseForge upload sends as the file changelog.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

addon_dir="${1:-}"
all="${2:-}"
if [[ -z "$addon_dir" || ! -d "$addon_dir" ]]; then
  echo "usage: tools/changelog.sh addons/<AddonName> [--all]" >&2
  exit 2
fi

addon_name="$(basename "$addon_dir")"
toc="$addon_dir/$addon_name.toc"
version=""
if [[ -f "$toc" ]]; then
  version="$(sed -n 's/^## Version:[[:space:]]*//p' "$toc" | head -1)"
fi
version="${version:-0.0.0}"

range=""
if [[ "$all" != "--all" ]]; then
  last_tag="$(git describe --tags --match "${addon_name}-v*" --abbrev=0 2>/dev/null || true)"
  # When the commit being released carries this addon's tag, start from the
  # previous one: the release notes describe what changed, not the release itself.
  exact_tag="$(git describe --tags --exact-match 2>/dev/null || true)"
  if [[ -n "$last_tag" && "$last_tag" == "$exact_tag" ]]; then
    last_tag="$(git describe --tags --match "${addon_name}-v*" --abbrev=0 "${last_tag}^" 2>/dev/null || true)"
  fi
  if [[ -n "$last_tag" ]]; then
    range="${last_tag}..HEAD"
  fi
fi

echo "## ${addon_name} ${version}"
echo
echo "_$(date -u +%Y-%m-%d)_"
echo
entries="$(git log --no-merges --format='- %s (`%h`)' ${range:+"$range"} -- "$addon_dir" | sed '/^[[:space:]]*$/d')"
if [[ -z "$entries" ]]; then
  echo "- No changes recorded for this addon."
else
  echo "$entries"
fi
