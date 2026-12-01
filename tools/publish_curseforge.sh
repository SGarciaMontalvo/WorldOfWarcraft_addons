#!/usr/bin/env bash
# Package one addon and upload that zip to its CurseForge project.
#
#   tools/publish_curseforge.sh addons/PriestGuide --dry-run
#   tools/publish_curseforge.sh addons/PriestGuide --project 1234567
#   tools/publish_curseforge.sh addons/PriestGuide --list-versions
#
# The API token is a credential of the whole account. This script never prints
# it and never writes it; it reads it from the first source that exists:
#
#   --key-file <path>   a file holding only the token, mode 600
#   $CF_API_KEY         what the GitHub workflow injects from repository secrets
#   ~/.config/curseforge/token
#
# Everything else also has a flag and an environment variable, so the same
# script runs by hand and in CI.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

api_base="${CF_API_BASE:-https://wow.curseforge.com/api}"

usage() {
  cat >&2 <<'USAGE'
usage: tools/publish_curseforge.sh addons/<AddonName> [options]

  --project <id>        CurseForge project id (env: CF_PROJECT_ID)
  --release-type <t>    release | beta | alpha (env: CF_RELEASE_TYPE, default: release)
  --game-version <v>    game version label sent with the file
                        (env: CF_GAME_VERSION, default: 1.60.1)
  --key-file <path>     file holding only the API token
  --dry-run             package and print everything, send nothing
  --list-versions       ask CurseForge for the game versions it knows and exit
  --grep <regex>        with --list-versions, filter the names (default: ^1\.6)
  -h, --help            this text
USAGE
}

addon_dir=""
project="${CF_PROJECT_ID:-}"
release_type="${CF_RELEASE_TYPE:-release}"
game_version="${CF_GAME_VERSION:-1.60.1}"
key_file=""
dry_run=0
list_versions=0
pattern='^1\.6'

while [[ $# -gt 0 ]]; do
  case "$1" in
    --project) project="${2:?--project needs a value}"; shift 2 ;;
    --release-type) release_type="${2:?--release-type needs a value}"; shift 2 ;;
    --game-version) game_version="${2:?--game-version needs a value}"; shift 2 ;;
    --key-file) key_file="${2:?--key-file needs a value}"; shift 2 ;;
    --dry-run) dry_run=1; shift ;;
    --list-versions) list_versions=1; shift ;;
    --grep) pattern="${2:?--grep needs a value}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "unknown option: $1" >&2; usage; exit 2 ;;
    *) addon_dir="$1"; shift ;;
  esac
done

die() { echo "error: $*" >&2; exit 1; }

# Validate the project id early: the number on the project page, nothing else.
if [[ -n "$project" && ! "$project" =~ ^[0-9]+$ ]]; then
  die "--project must be the numeric id on the project page (got: $project)"
fi

case "$release_type" in
  release|beta|alpha) ;;
  *) die "--release-type must be release, beta or alpha (got: $release_type)" ;;
esac

# Resolve the token before anything else, without ever echoing it.
api_key=""
if [[ -n "$key_file" ]]; then
  [[ -r "$key_file" ]] || die "cannot read --key-file $key_file"
  api_key="$(tr -d '\r\n' < "$key_file")"
  mode="$(stat -c '%a' "$key_file" 2>/dev/null || true)"
  case "$mode" in
    *[4-7]*) echo "warning: $key_file is readable beyond its owner (mode $mode); run chmod 600 on it" >&2 ;;
  esac
elif [[ -n "${CF_API_KEY:-}" ]]; then
  api_key="$CF_API_KEY"
elif [[ -r "${HOME}/.config/curseforge/token" ]]; then
  api_key="$(tr -d '\r\n' < "${HOME}/.config/curseforge/token")"
fi

if [[ $list_versions -eq 1 ]]; then
  [[ -n "$api_key" ]] || die "no API token: --key-file, CF_API_KEY or ~/.config/curseforge/token"
  CF_PATTERN="$pattern" curl -sS --fail-with-body \
    -H "X-Api-Token: ${api_key}" \
    "${api_base}/game/versions" \
  | python3 -c '
import json, os, re, sys

pattern = re.compile(os.environ["CF_PATTERN"])
versions = json.load(sys.stdin)
rows = [(v.get("name", ""), v.get("id", "")) for v in versions if pattern.search(v.get("name", ""))]
if not rows:
    print("no game version matches the pattern", file=sys.stderr)
    sys.exit(1)
for name, ident in rows:
    print(f"{name}\t{ident}")
'
  exit 0
fi

if [[ -z "$addon_dir" ]]; then
  usage
  exit 2
fi
[[ -d "$addon_dir" ]] || die "not a directory: $addon_dir"

addon_name="$(basename "$addon_dir")"
toc="$addon_dir/$addon_name.toc"
[[ -f "$toc" ]] || die "missing $toc (the .toc file must be named after the addon folder)"

version="$(sed -n 's/^## Version:[[:space:]]*//p' "$toc" | head -1 | tr -d '\r' | sed 's/[[:space:]]*$//')"
[[ -n "$version" ]] || die "$toc has no ## Version line"

tools/package.sh "$addon_dir" >/dev/null
zip="dist/${addon_name}-${version}.zip"
[[ -f "$zip" ]] || die "packaging produced no $zip"

changelog="$(tools/changelog.sh "$addon_dir")"
metadata="$(
  ADDON="$addon_name" VERSION="$version" RELEASE_TYPE="$release_type" \
  GAME_VERSION="$game_version" CHANGELOG="$changelog" python3 -c '
import json, os

print(json.dumps({
    "changelog": os.environ["CHANGELOG"],
    "changelogType": "markdown",
    "displayName": f'"'"'{os.environ["ADDON"]}-{os.environ["VERSION"]}'"'"',
    "releaseType": os.environ["RELEASE_TYPE"],
    "gameVersions": [os.environ["GAME_VERSION"]],
}))
'
)"

endpoint="${api_base}/projects/${project:-<project-id>}/upload"

echo "addon:        ${addon_name} ${version}"
echo "zip:          ${zip} ($(wc -c < "$zip") bytes)"
echo "project:      ${project:-<unset>}  (has to be the ${addon_name} project)"
echo "release type: ${release_type}"
echo "game version: ${game_version}"
echo "changelog:    ${changelog%%$'\n'*}"

if [[ $dry_run -eq 1 ]]; then
  echo "endpoint:     ${endpoint}"
  echo "metadata:     ${metadata}"
  echo "dry run: nothing was sent"
  exit 0
fi

[[ -n "$project" ]] || die "the project id is required to upload: --project or CF_PROJECT_ID"
[[ -n "$api_key" ]] || die "no API token: --key-file, CF_API_KEY or ~/.config/curseforge/token"

body_file="$(mktemp)"
trap 'rm -f "$body_file"' EXIT

status="$(
  curl -sS -o "$body_file" -w '%{http_code}' \
    -X POST "${endpoint}" \
    -H "X-Api-Token: ${api_key}" \
    -F "metadata=${metadata};type=application/json" \
    -F "file=@${zip}"
)"

if [[ "$status" != 2* ]]; then
  echo "upload failed: HTTP ${status}" >&2
  cat "$body_file" >&2
  exit 1
fi

echo "uploaded: HTTP ${status}"
python3 - "$body_file" <<'PY' || cat "$body_file"
import json, sys

with open(sys.argv[1], encoding="utf-8") as handle:
    raw = handle.read().strip()
try:
    payload = json.loads(raw)
except ValueError:
    print(raw)
    raise SystemExit(1)
print(f"  file id: {payload.get('id', '<unknown>')}")
print("  check it at the project page; CurseForge may hold it for review")
PY
