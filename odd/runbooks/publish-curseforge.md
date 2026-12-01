# Publishing an addon on CurseForge

Two halves. CurseForge has no API to create a project, so the first half is done
once, by hand, in the Author Console. The second half is a tag, and the rest is
automated.

## What is automated, and what is not

| Step | Who |
| --- | --- |
| Project, name, summary, license, category, logo | **by hand, once** (Author Console) |
| API token | **by hand, once** (the account page) |
| Project ids and token stored as repository variables/secrets | **by hand, once** (`gh`) |
| Version bump in the `.toc` | by hand, with the change |
| Tests, zip, GitHub release, CurseForge upload | **automated** on tag |

## 1. Create the projects (once)

1. Sign in at <https://authors.curseforge.com> and accept the author terms.
2. *Projects → Create a Project*:
   - game: **World of Warcraft**
   - two separate projects: one per addon. CurseForge has no notion of "repo".
   - category: `Utility` for Better Bags Forever, `Interface` for Priest Guide
   - license: the one `LICENSE` declares (All Rights Reserved today)
   - description: reuse the section of `README.md` for that addon
3. The first file of a brand new project goes through manual review; ask nothing,
   just expect a delay.

The project id is the number in the sidebar of the project page. Write it down
next to the project name: nothing in the pipeline can tell a mixed-up id from a
correct one, so a swap uploads the zip to the wrong project and the run stays
green.

## 2. Store the credentials (once)

The API token belongs to the whole account: it can upload to every project. It
is never committed, never pasted in a chat and never printed by a script.

```bash
gh secret set CF_API_KEY                      # paste the token, no shell history
gh variable set CF_PROJECT_ID_BBF --body 1234567
gh variable set CF_PROJECT_ID_PG  --body 7654321
gh variable set CF_GAME_VERSION   --body 1.60.1   # only if the default is wrong
```

For local runs, put the same token in `~/.config/curseforge/token` with
`chmod 600`. `tools/publish_curseforge.sh` reads `--key-file`, then
`$CF_API_KEY`, then that file, in that order.

## 3. Confirm the game version label

CurseForge keeps its own version list, and the upload has to name a version it
knows. Forever (`1.60.1`, interface `16001`) is a recent client, so check first:

```bash
tools/publish_curseforge.sh --list-versions          # names matching ^1\.6
tools/publish_curseforge.sh --list-versions --grep Forever
```

If `1.60.1` is not there, the upload would publish a file nobody with that
client can install. Ask CurseForge to add the version, and meanwhile ship
through the GitHub release only.

## 4. Publish (every release)

```bash
# 1. bump the version of the addon you are releasing
$EDITOR addons/PriestGuide/PriestGuide.toc        # ## Version: 0.2.0
tools/test/run.sh
git add -A && git commit -m "chore(priest-guide): 0.2.0"

# 2. dry run: packaging, notes and metadata, no request sent
tools/publish_curseforge.sh addons/PriestGuide --project 7654321 --dry-run

# 3. tag: this is what publishes
git tag PriestGuide-v0.2.0
git push origin PriestGuide-v0.2.0
```

The tag is `v<version>` and must match the `.toc`, otherwise
`tools/check_release.sh` stops the job. Only the addon named in the tag is
built: `BetterBagsForever-v0.4.0` never touches Priest Guide.

`--release-type beta` (or `CF_RELEASE_TYPE=beta`) marks the file as a beta in
CurseForge; the default is `release`.

## 5. Verify

```bash
gh run list --workflow publish --limit 3
gh release view PriestGuide-v0.2.0
```

Then open the project page: the file has to be listed with the right game
version, and the zip has to weigh less than the local one because `test/` is
excluded.

## What each script does

- `tools/package.sh <addon>` — zip into `dist/`, addon folder on top, no tests,
  no `.git`, no editor droppings.
- `tools/changelog.sh <addon> [--all]` — markdown notes from the commits that
  touch that addon folder, since its previous tag.
- `tools/check_release.sh <addon> <tag>` — the tag and the `.toc` version agree.
- `tools/publish_curseforge.sh <addon> [...]` — packages, builds the metadata,
  uploads. `--dry-run` for everything except the request.

## Known limits

- One CurseForge mechanism only: either this workflow or their "package tagged
  commits" webhook. Both at once publish the same tag twice.
- The upload API takes one file per request; two addons, two jobs.
- CurseForge reviews the first file of each project; a rejection is a message on
  the project page, not a workflow failure.
- The project id is trusted as given: `CF_PROJECT_ID_PG` holding Better Bags'
  number uploads the Priest Guide zip to the Better Bags project, and CurseForge
  answers 201. The script only rejects a non-numeric id. Check the pair once, by
  hand, and the runbook line above is the only guard.
- Without `vars.CF_PROJECT_ID_*` the job still builds and releases, prints a
  `::warning::` and uploads nothing to CurseForge.
- The token travels as a `curl` header, so it is in the process arguments. On a
  GitHub-hosted runner that namespace belongs to the job; on a self-hosted
  runner another process could read it with `ps`. It never reaches the logs
  either way.
