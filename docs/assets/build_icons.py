#!/usr/bin/env python3
"""Build the local icon set for the Shadow Priest PvP guide.

For every spell and talent the guide mentions it asks the Wowhead tooltip API for
the official Blizzard Spanish name (locale 6 = esES) and for the client icon
name, then downloads that icon from the Wowhead CDN into ``docs/assets/icons/``.
Finally it writes ``docs/assets/manifest.json``, the only source of truth the
HTML reads for names and icon files.

Five talents exist only in the Forever client and have no Wowhead entity yet:
their names follow Blizzard's Spanish naming of the ability they modify and they
borrow that ability's icon. They are flagged ``source: derived``.

Run from the repository root (network access needed once):

    python3 docs/assets/build_icons.py           # fetch what is missing
    python3 docs/assets/build_icons.py --force   # re-fetch every icon
"""

import argparse
import http.client
import json
import os
import sys
from urllib.parse import urlsplit

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
ASSETS = os.path.join(ROOT, "docs", "assets")
ICONS = os.path.join(ASSETS, "icons")

TOOLTIP_CLASSIC = "https://nether.wowhead.com/classic/tooltip/spell/{id}?locale=6"
TOOLTIP_RETAIL = "https://nether.wowhead.com/tooltip/spell/{id}?locale=6"
ICON_CDN = "https://wow.zamimg.com/images/wow/icons/large/{icon}.jpg"
USER_AGENT = "Mozilla/5.0 (X11; Linux x86_64) warcraft-guide-assets/1.0"

# key -> spell id. The key names the icon file and the manifest entry.
SPELLS = {
    "mindblast": 8092,
    "mindflay": 15407,
    "swpain": 589,
    "devouringplague": 2944,
    "swdeath": 32379,
    "psychicscream": 8122,
    "silence": 15487,
    "pwshield": 17,
    "shadowform": 15473,
    "vampiricembrace": 15286,
    "mindvision": 2096,
    "fade": 586,
    "manaburn": 8129,
    "innerfocus": 14751,
    "shadowfiend": 34433,
    "innerfire": 588,
    "pwfortitude": 21562,
    "blackout": 15326,
    "shadowfocus": 15330,
    "improvedmindblast": 15316,
    "improvedswpain": 15317,
    "improvedpsychicscream": 15448,
    "shadowweaving": 15332,
    "darkness": 15310,
    "silentresolve": 14785,
    "mentalstrength": 18555,
    "mentalagility": 14781,
    "meditation": 14777,
    "improvedpwshield": 14769,
}

# Names the classic tooltip localises badly; the retail entity has the right one.
NAME_OVERRIDES = {
    # The classic tooltip localises these badly; these are the official strings.
    "vampiricembrace": "Abrazo vampírico",
    "swpain": "Palabra de las Sombras: dolor",
    "fade": "Desvanecerse",
    "improvedpwshield": "Palabra de poder mejorada: escudo",
}

FOREVER_ONLY = {
    "improvedmindflay": {
        "id": 1225139,
        "es": "Despelleje mental mejorado",
        "icon": "spell_shadow_siphonmana",
        "based_on": "Despelleje mental",
    },
    "devouringcontagion": {
        "id": 1309950,
        "es": "Contagio devorador",
        "icon": "spell_shadow_blackplague",
        "based_on": "Peste devoradora",
    },
    "earlydemise": {
        "id": 1310076,
        "es": "Muerte temprana",
        "icon": "spell_shadow_demonicfortitude",
        "based_on": "Palabra de las Sombras: muerte",
    },
    "darkinspiration": {
        "id": 1326159,
        "es": "Inspiración oscura",
        "icon": "spell_shadow_burningspirit",
        "based_on": "Enfoque de las Sombras",
    },
    "twindisciplines": {
        "id": 1225132,
        "es": "Disciplinas gemelas",
        "icon": "spell_holy_magicalsentry",
        "based_on": "talento de Disciplina",
    },
}


def validate_https(url):
    """Refuse anything that is not an absolute HTTPS URL."""
    parts = urlsplit(url)
    if parts.scheme != "https" or not parts.hostname:
        raise ValueError(f"refusing non-https url: {url}")
    return parts


def https_get(url):
    """GET an HTTPS URL and return (status, body). Explicit HTTPS, no schemes."""
    parts = validate_https(url)
    connection = http.client.HTTPSConnection(parts.hostname, parts.port or 443, timeout=25)
    target = parts.path or "/"
    if parts.query:
        target = f"{target}?{parts.query}"
    try:
        connection.request("GET", target, headers={"User-Agent": USER_AGENT, "Accept": "*/*"})
        response = connection.getresponse()
        return response.status, response.read()
    finally:
        connection.close()


def fetch_json(url):
    """Return the decoded JSON body, or None when the entity is unknown."""
    try:
        status, raw = https_get(url)
    except (OSError, http.client.HTTPException, ValueError) as error:
        print(f"  network error for {url}: {error}", file=sys.stderr)
        return None
    if status == 404:
        return None
    if status != 200:
        print(f"  HTTP {status} for {url}", file=sys.stderr)
        return None
    try:
        payload = json.loads(raw.decode("utf-8"))
    except (UnicodeDecodeError, ValueError):
        print(f"  unreadable body for {url}", file=sys.stderr)
        return None
    if not isinstance(payload, dict) or payload.get("error"):
        return None
    return payload


def lookup(spell_id):
    """Classic first (Forever is a classic-era client), retail as fallback."""
    for url, source in (
        (TOOLTIP_CLASSIC.format(id=spell_id), "classic"),
        (TOOLTIP_RETAIL.format(id=spell_id), "retail"),
    ):
        payload = fetch_json(url)
        if payload and payload.get("name") and payload.get("icon"):
            return payload["name"], payload["icon"], source
    return None


def icon_size(path):
    try:
        return os.path.getsize(path)
    except OSError:
        return 0


def download_icon(icon, path, force):
    if not force and icon_size(path) > 500:
        return "cached"
    try:
        status, data = https_get(ICON_CDN.format(icon=icon))
    except (OSError, http.client.HTTPException, ValueError) as error:
        raise RuntimeError(f"cannot download {icon}: {error}") from error
    if status != 200:
        raise RuntimeError(f"cannot download {icon}: HTTP {status}")
    if len(data) < 500 or not data.startswith(b"\xff\xd8"):
        raise RuntimeError(f"payload for {icon} is not a JPEG")
    try:
        with open(path, "wb") as handle:
            handle.write(data)
    except OSError as error:
        raise RuntimeError(f"cannot write {path}: {error}") from error
    return "downloaded"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--force", action="store_true", help="re-download every icon")
    args = parser.parse_args()

    try:
        os.makedirs(ICONS, exist_ok=True)
    except OSError as error:
        print(f"cannot create {ICONS}: {error}", file=sys.stderr)
        return 1
    spells = {}
    problems = []

    for key, spell_id in sorted(SPELLS.items()):
        found = lookup(spell_id)
        if not found:
            problems.append(f"{key} (id {spell_id}): Wowhead has no name for it")
            continue
        name, icon, source = found
        spells[key] = {
            "id": spell_id,
            "es": NAME_OVERRIDES.get(key, name),
            "icon": icon,
            "source": source,
            "based_on": None,
        }

    for key, entry in FOREVER_ONLY.items():
        spells[key] = {
            "id": entry["id"],
            "es": entry["es"],
            "icon": entry["icon"],
            "source": "derived",
            "based_on": entry["based_on"],
        }

    for key in sorted(spells):
        entry = spells[key]
        path = os.path.join(ICONS, key + ".jpg")
        entry["file"] = "assets/icons/" + key + ".jpg"
        entry["bytes"] = None
        try:
            status = download_icon(entry["icon"], path, args.force)
            entry["bytes"] = icon_size(path)
        except RuntimeError as error:
            problems.append(f"{key}: {error}")
            continue
        print(f"{key:<22} {entry['es']:<34} {entry['icon']:<32} {status:<11} {entry['bytes']:>6} B")

    manifest = {
        "source": {
            "names": "Wowhead tooltip API, locale=6 (esES): la localización oficial de Blizzard",
            "icons": ICON_CDN,
            "maps": "https://wow.zamimg.com/images/wow/maps/enus/original/<zoneId>.jpg",
            "copyright": "Iconos y mapas son (c) Blizzard Entertainment; aquí se usan como material de consulta personal.",
        },
        "spells": spells,
    }
    try:
        with open(os.path.join(ASSETS, "manifest.json"), "w", encoding="utf-8") as handle:
            json.dump(manifest, handle, ensure_ascii=False, indent=2)
            handle.write("\n")
    except OSError as error:
        print(f"cannot write manifest: {error}", file=sys.stderr)
        return 1

    print(f"\n{len(spells)} entradas -> {ICONS}")
    if problems:
        print("\nAVISOS:", file=sys.stderr)
        for line in problems:
            print("  - " + line, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
