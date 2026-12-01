#!/usr/bin/env bash
# Print the release notes of one addon as markdown, built from git history.
#
#   tools/changelog.sh addons/PriestGuide         # since the previous release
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
  version="$(sed -n 's/^## Version:[[:space:]]*//p' "$toc" | head -1 | tr -d '\r' | sed 's/[[:space:]]*$//')"
fi
version="${version:-0.0.0}"

range=""
if [[ "$all" != "--all" ]]; then
  # The release tag is never part of its own notes: when HEAD carries this
  # addon's tag, start below it. The base is the highest version that is an
  # ancestor of HEAD, not the nearest tag, so a hotfix tagged out of order does
  # not drag in commits that were already released.
  release_tag="$(git describe --tags --exact-match --match "${addon_name}-v*" 2>/dev/null || true)"
  previous=""
  while read -r tag; do
    [[ -z "$tag" ]] && continue
    [[ "$tag" == "$release_tag" ]] && continue
    if git merge-base --is-ancestor "$tag" HEAD 2>/dev/null; then
      previous="$tag"
      break
    fi
  done < <(git tag --list "${addon_name}-v*" --sort=-v:refname)
  if [[ -n "$previous" ]]; then
    range="${previous}..HEAD"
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
