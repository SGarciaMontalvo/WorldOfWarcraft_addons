#!/usr/bin/env python3
"""Fetch a portrait for every dungeon boss and record it in boss_portraits.json.

Source: classicdb.ch, which keeps the classic NPC model renders as
``/models/<id>.gif``. For each dungeon we read the zone page, which embeds its
creatures as ``{name:'...', ..., id:NNN}``, and match our Spanish boss names
against the English creature names using the distinctive proper noun (the words
that translation does not touch: ``Smite``, ``Gordok``, ``Zum'rah``,
``Rivendare``...). A boss with no match keeps no portrait and the guide draws an
emblem instead, so nothing is invented.

Run from the repository root (needs network once):

    python3 tools/wiki/fetch_boss_portraits.py
    python3 tools/wiki/fetch_boss_portraits.py --force
"""

import argparse
import http.client
import json
import os
import re
import sys
import unicodedata
from urllib.parse import urlsplit

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WIKI = os.path.join(ROOT, "tools", "wiki")
DUNGEONS = os.path.join(WIKI, "dungeons.json")
PORTRAITS_JSON = os.path.join(WIKI, "boss_portraits.json")
OUT_DIR = os.path.join(ROOT, "docs", "assets", "bosses")
UA = "Mozilla/5.0 (X11; Linux x86_64) warcraft-guide-assets/1.0"

BASE = "https://classicdb.ch"

# dungeon key -> classic zone id (the ones without art in the wiki use the same ids)
ZONES = {
    "sima-ignea": 2437, "minas-muerte": 1581, "colmillo-oscuro": 209, "cuevas-lamentos": 718,
    "brazanegra": 719, "las-mazmorras": 717, "gnomeregan": 721, "horado-rajacieno": 491,
    "monasterio-escarlata": 796, "zahurda-rojocieno": 722, "uldaman": 1337, "maraudon": 2100,
    "zul-farrak": 1176, "atal-hakkar": 1477, "profundidades-rocanegra": 1584,
    "cumbre-rocanegra": 1583, "la-masacre": 2557, "stratholme": 2017, "scholomance": 2057,
}

# Palabras que la traducción cambia: no sirven para emparejar.
STOP = {
    "senor", "senora", "rey", "reina", "principe", "princesa", "capitan", "jefe", "jefa",
    "general", "alto", "alta", "comandante", "maestro", "doctor", "doctora", "director",
    "medico", "brujo", "archimago", "sombra", "guardian", "supremo", "el", "la", "los", "las",
    "de", "del", "y", "inquisidora", "inquisidor", "cazador", "magistrado", "archivero",
    "embajador", "hidromantica", "seis", "sacerdotes",
    "armeria", "armería", "cementerio", "biblioteca", "catedral", "este", "oeste", "norte",
}

# Some zone pages carry a `tag:` field and some do not; both look like
# {name:'...', ..., minlevel:N, ..., id:N}. [^{}] keeps us inside one object.
CREATURE = re.compile(
    r"\{name:'((?:[^'\\]|\\.)*)'[^{}]{0,400}?minlevel:\d+[^{}]{0,400}?id:(\d+)\}"
)
MODEL = re.compile(r'src="/models/(\d+)\.gif"')


def https_get(path):
    parts = urlsplit(BASE + path)
    if parts.scheme != "https" or not parts.hostname:
        raise ValueError(f"bad url: {path}")
    conn = http.client.HTTPSConnection(parts.hostname, 443, timeout=30)
    try:
        conn.request("GET", parts.path + (("?" + parts.query) if parts.query else ""),
                     headers={"User-Agent": UA})
        response = conn.getresponse()
        return response.status, response.read()
    finally:
        conn.close()


def fetch_text(path):
    status, body = https_get(path)
    if status != 200:
        return ""
    try:
        return body.decode("utf-8", "replace")
    except (UnicodeDecodeError, AttributeError):
        return ""


def slug(text):
    plain = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode("ascii")
    plain = re.sub(r"[^a-z0-9]+", "-", plain.lower().replace("'", "").replace("’", ""))
    return plain.strip("-") or "jefe"


def tokens(name):
    words = re.split(r"[^0-9A-Za-zÁÉÍÓÚÜÑáéíóúüñ'’]+", name)
    out = []
    for word in words:
        clean = word.strip("'’")
        if len(clean) < 4:
            continue
        if clean.lower() in STOP:
            continue
        out.append(clean)
    return out


def zone_creatures(zone_id):
    page = fetch_text(f"/?zone={zone_id}")
    found = {}
    for name, cid in CREATURE.findall(page):
        clean = name.replace("\\'", "'")
        found.setdefault(clean, cid)
    return found


def match(boss_name, creatures):
    """Best creature for a Spanish boss name, by shared proper noun."""
    wanted = [t.lower() for t in tokens(boss_name)]
    if not wanted:
        return None, None
    best = None
    for creature, cid in creatures.items():
        low = creature.lower()
        hits = sum(1 for token in wanted if token in low)
        if not hits:
            continue
        score = (hits, -abs(len(creature) - len(boss_name)))
        if best is None or score > best[0]:
            best = (score, creature, cid)
    if best is None:
        return None, None
    return best[1], best[2]


def model_id(npc_id):
    page = fetch_text(f"/?npc={npc_id}")
    found = MODEL.search(page)
    return found.group(1) if found else None


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--force", action="store_true")
    args = parser.parse_args()

    try:
        with open(DUNGEONS, encoding="utf-8") as handle:
            dungeons = json.load(handle)["dungeons"]
    except (OSError, ValueError, KeyError) as error:
        raise SystemExit(f"cannot read {DUNGEONS}: {error}") from error
    try:
        os.makedirs(OUT_DIR, exist_ok=True)
    except OSError as error:
        raise SystemExit(f"cannot create {OUT_DIR}: {error}") from error

    portraits = {}
    misses = []
    for dungeon in dungeons:
        zone = ZONES.get(dungeon["key"])
        bosses = dungeon.get("bosses") or []
        if not zone or not bosses:
            continue
        creatures = zone_creatures(zone)
        for boss in bosses:
            creature, npc_id = match(boss["name"], creatures)
            if not npc_id:
                misses.append(f'{dungeon["key"]}/{boss["name"]}')
                continue
            model = model_id(npc_id)
            if not model:
                misses.append(f'{dungeon["key"]}/{boss["name"]} (sin modelo)')
                continue
            target = os.path.join(OUT_DIR, slug(boss["name"]) + ".gif")
            if args.force or not os.path.exists(target):
                status, body = https_get(f"/models/{model}.gif")
                if status != 200 or len(body) < 1000:
                    misses.append(f'{dungeon["key"]}/{boss["name"]} (descarga {status})')
                    continue
                try:
                    with open(target, "wb") as handle:
                        handle.write(body)
                except OSError as error:
                    raise SystemExit(f"cannot write {target}: {error}") from error
            portraits[f'{dungeon["key"]}|{boss["name"]}'] = {
                "file": "assets/bosses/" + slug(boss["name"]) + ".gif",
                "creature": creature,
                "npc": npc_id,
            }

    try:
        with open(PORTRAITS_JSON, "w", encoding="utf-8") as handle:
            json.dump({"source": BASE, "portraits": portraits}, handle, ensure_ascii=False, indent=1)
            handle.write("\n")
    except OSError as error:
        raise SystemExit(f"cannot write {PORTRAITS_JSON}: {error}") from error

    print(f"retratos: {len(portraits)} de {sum(len(d.get('bosses') or []) for d in dungeons)} jefes")
    if misses:
        print("sin retrato (se dibuja un emblema):")
        for line in misses:
            print("  " + line)
    return 0


if __name__ == "__main__":
    sys.exit(main())
