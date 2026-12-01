#!/usr/bin/env python3
"""Build the Priest wiki for WoW: Forever.

Structure:

    tools/wiki/*.html          hand-written body fragments (portada, configuraciones,
                              duelos, fuentes) — the only pages edited by hand
    tools/wiki/dungeons.json   28 dungeons: level, zone, art, bosses, advice
    tools/wiki/battlegrounds.json  4 battlegrounds with map and plan per spec
    tools/wiki/site.json       page order, titles, navigation labels
    tools/wiki/wiki.css        shared skin

    docs/wiki/*.html           generated pages
    docs/wiki/mazmorras/<key>.html    one page per dungeon
    docs/wiki/campos/<key>.html       one page per battleground
    addons/PriestGuide/data.lua       the same guide, as data for the addon

Run from the repository root:

    python3 tools/build_wiki.py
"""

import datetime
import html
import json
import os
import re
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, "tools", "wiki")
OUT = os.path.join(ROOT, "docs", "wiki")
LUA_OUT = os.path.join(ROOT, "addons", "PriestGuide", "data.lua")

SHELL = """<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title} · Guía del Sacerdote · WoW: Forever</title>
<meta name="description" content="{description}">
<link rel="stylesheet" href="{root}wiki.css">
</head>
<body class="page-{key}">
<a class="skip" href="#contenido">Saltar al contenido</a>

<header class="topbar">
  <div class="brand">
    <img class="brand-icon" src="{root}../assets/icons/shadowform.jpg" alt="" width="34" height="34">
    <div>
      <p class="brand-title">Guía del Sacerdote</p>
      <p class="brand-sub">WoW: Forever · {spec_line}</p>
    </div>
  </div>
  <nav class="nav" aria-label="Secciones de la wiki">
{nav}
  </nav>
</header>

<div class="layout">
  <aside class="side" aria-label="Índice de la página">
    <p class="side-title">En esta página</p>
{toc}
  </aside>

  <main id="contenido">
    <nav class="crumbs" aria-label="Migas de pan">
{crumbs}
    </nav>
{body}
  </main>
</div>

<footer class="foot">
  <p class="foot-stamp">{stamp}</p>
  <p>Nombres de hechizos y zonas en la <strong>localización oficial de Blizzard en castellano</strong>;
  iconos y mapas son del cliente (<span class="copy">© Blizzard Entertainment</span>).</p>
  <p><a href="{root}fuentes.html">Fuentes y créditos</a> · <a href="{root}index.html">Volver a la portada</a></p>
</footer>
</body>
</html>
"""

SPEC_LABEL = {"disc": "Disciplina", "holy": "Sagrado", "shadow": "Sombras"}


def read_text(path):
    try:
        with open(path, encoding="utf-8") as handle:
            return handle.read()
    except OSError as error:
        raise SystemExit(f"cannot read {path}: {error}") from error


def write_text(path, text):
    try:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(text)
    except OSError as error:
        raise SystemExit(f"cannot write {path}: {error}") from error


def load_json(name):
    path = os.path.join(SOURCE, name)
    try:
        return json.loads(read_text(path))
    except ValueError as error:
        raise SystemExit(f"{name} is not valid JSON: {error}") from error


def esc(value):
    return html.escape(str(value), quote=True)


def build_toc(body):
    items = []
    for line in body.splitlines():
        if line.strip().startswith("<h2 id="):
            anchor = line.split('<h2 id="', 1)[1].split('"', 1)[0]
            label = line.split(">", 1)[1].split("</h2>", 1)[0]
            label = re.sub(r"<[^>]+>", "", label).strip()
            items.append((anchor, label))
    if not items:
        return '    <p class="side-empty">Página breve.</p>'
    return "\n".join(f'    <a href="#{a}">{esc(t)}</a>' for a, t in items)


def nav_html(pages, current, root=""):
    return "\n".join(
        f'    <a href="{root}{page["file"]}"'
        + (' class="current" aria-current="page"' if page["key"] == current else "")
        + f'>{page["label"]}</a>'
        for page in pages
    )


def shell(title, description, spec_line, key, nav_current, crumbs, body, root, pages, stamp):
    return SHELL.format(
        title=esc(title), description=esc(description), spec_line=esc(spec_line),
        key=key, nav=nav_html(pages, nav_current, root), toc=build_toc(body),
        crumbs=crumbs, body=body, root=root, stamp=stamp,
    )



# Nombres que usé en la guía antes de comprobar el nombre oficial de Blizzard.
ALIASES = {
    "Resguardo de miedo": "Custodia de miedo",
    "Dispensar magia": "Disipar magia",
    "Dispensar enfermedad": "Curar enfermedad",
    "Rezo de sanación": "Rezo de curación",
    "Vinculación sagrada": "Sanación conjunta",
    "Escudo divino": "Égida divina",
    "Punición": "Acometida",
}

SKIP_TAGS = {"a", "code", "pre", "h1", "h2", "script", "style"}


def load_optional_json(path):
    """JSON de un fichero que puede no existir todavía (por ejemplo, los retratos)."""
    if not os.path.exists(path):
        return {}
    try:
        return json.loads(read_text(path))
    except ValueError as error:
        raise SystemExit(f"{os.path.basename(path)} is not valid JSON: {error}") from error


def spell_registry():
    """Nombre oficial -> icono y URL de Wowhead, desde el manifest y los extras."""
    entries = {}
    manifest = os.path.join(ROOT, "docs", "assets", "manifest.json")
    if os.path.exists(manifest):
        for item in load_optional_json(manifest).get("spells", {}).values():
            if not item.get("es") or not item.get("file"):
                continue
            source = item.get("source", "classic")
            url = None
            if source == "classic":
                url = f'https://www.wowhead.com/classic/spell={item["id"]}'
            elif source == "retail":
                url = f'https://www.wowhead.com/spell={item["id"]}'
            entries[item["es"]] = {"file": item["file"], "url": url}
    extra = os.path.join(SOURCE, "spells_extra.json")
    if os.path.exists(extra):
        for item in load_optional_json(extra).get("spells", {}).values():
            if item.get("es") and item.get("file"):
                entries.setdefault(item["es"], {
                    "file": item["file"],
                    "url": f'https://www.wowhead.com/classic/spell={item["id"]}',
                })
    return entries


def linkify(markup, registry, prefix):
    """Icono + enlace de Wowhead cada vez que aparece un hechizo del catálogo.

    Solo toca nodos de texto: nunca atributos ni el interior de un enlace, un
    bloque de código o un título de sección."""
    if not registry:
        return markup
    names = sorted(registry, key=len, reverse=True)
    pattern = re.compile("|".join(re.escape(n) for n in names), re.IGNORECASE)
    by_lower = {n.lower(): n for n in names}

    out = []
    skipping = 0
    for chunk in re.split(r"(<[^>]+>)", markup):
        if not chunk:
            continue
        if chunk.startswith("<"):
            tag = re.match(r"</?\s*([a-zA-Z0-9]+)", chunk)
            name = tag.group(1).lower() if tag else ""
            if name in SKIP_TAGS:
                if chunk.startswith("</"):
                    skipping = max(0, skipping - 1)
                elif not chunk.endswith("/>"):
                    skipping += 1
            out.append(chunk)
            continue
        if skipping:
            out.append(chunk)
            continue

        def swap(match):
            canonical = by_lower[match.group(0).lower()]
            info = registry[canonical]
            icon = f'<img class="spell-ico" src="{prefix}{info["file"]}" alt="" width="18" height="18" loading="lazy">'
            if info.get("url"):
                return (f'<a class="spell-ref" href="{info["url"]}" target="_blank" '
                        f'rel="noopener" title="{esc(canonical)} en Wowhead">{icon}'
                        f'<span>{canonical}</span></a>')
            return f'<span class="spell-ref plain">{icon}<span>{canonical}</span></span>'

        out.append(pattern.sub(swap, chunk))
    return "".join(out)


def apply_aliases(markup):
    for old, new in ALIASES.items():
        markup = markup.replace(old, new)
    return markup


# ----------------------------------------------------------------- dungeons

BANDS = [
    ("13-20", "Niveles 13 a 20", 13, 20),
    ("20-30", "Niveles 20 a 30", 20, 30),
    ("30-45", "Niveles 30 a 45", 30, 45),
    ("45-60", "Niveles 45 a 60", 45, 60),
]


def band_of(level):
    """Tramo al que pertenece una mazmorra, a partir de su nivel más bajo."""
    numbers = [int(n) for n in re.findall(r"\d+", level or "")] or [60]
    low = numbers[0]
    for key, _label, start, end in BANDS:
        if start <= low < end:
            return key
    return BANDS[-1][0]


def dungeon_card(d):
    """Tarjeta con la imagen a sangre, el título encima y los datos abajo."""
    image = d.get("image")
    if image:
        media = f'<img class="dg-img" src="{image}" alt="" width="400" height="300" loading="lazy">'
        style = ""
    else:
        initial = esc(d["name"][:1].upper())
        media = f'<div class="dg-img emblem" aria-hidden="true">{initial}</div>'
        style = ' style="--dg-hue:0"'
    bosses = len(d.get("bosses") or [])
    count = f"{bosses} jefes" if bosses else "sin jefes"
    flag = ('<span class="dg-flag new">nueva</span>'
            if d["key"] in NEW_DUNGEONS else "")
    faction = f'<span class="dg-faction">{esc(d["faction"])}</span>' if d.get("faction") else ""
    return f"""    <a class="dg-card" href="mazmorras/{d['key']}.html" data-band="{band_of(d['level'])}"{style}>
      <div class="dg-media">
        {media}
        <span class="dg-scrim" aria-hidden="true"></span>{flag}
        <div class="dg-overlay">
          <h3>{esc(d['name'])}</h3>
          <p class="dg-cat">Mazmorra {faction}</p>
        </div>
        <div class="dg-foot">
          <span class="dg-level">{esc(d['level'])}</span>
          <span class="dg-count">{count}</span>
          <span class="dg-zone">{esc(d['zone'])}</span>
        </div>
      </div>
    </a>"""


NEW_DUNGEONS = {"salon-feudales", "ruinas-lordaeron", "excavacion", "dalaran",
                "ciudad-sumergida", "kroldok", "alcaz", "faucenegra", "bancal-creador"}


def dungeon_index(dungeons):
    """Catálogo con filtro por tramo y una sección por tramo."""
    counts = {}
    for d in dungeons:
        counts[band_of(d["level"])] = counts.get(band_of(d["level"]), 0) + 1
    buttons = ['      <button type="button" class="dg-filter is-on" data-filter="all">'
               f'Todas <em>{len(dungeons)}</em></button>']
    for key, label, _start, _end in BANDS:
        if not counts.get(key):
            continue
        buttons.append(f'      <button type="button" class="dg-filter" data-filter="{key}">'
                       f'{label} <em>{counts[key]}</em></button>')
    sections = []
    for key, label, _start, _end in BANDS:
        group = [d for d in dungeons if band_of(d["level"]) == key]
        if not group:
            continue
        cards = "\n".join(dungeon_card(d) for d in group)
        sections.append(f"""  <section class="dg-group" data-band="{key}">
    <h3 class="dg-group-title">{label} <span>{len(group)}</span></h3>
    <div class="dg-grid">
{cards}
    </div>
  </section>""")
    return ("<div class=\"dindex\">\n  <div class=\"dg-filters\" role=\"group\" "
            "aria-label=\"Filtrar mazmorras por nivel\">\n" + "\n".join(buttons) +
            "\n  </div>\n" + "\n".join(sections) + "\n</div>")


def sub(value):
    """Ruta de imagen relativa a una página que vive un nivel por debajo de docs/wiki."""
    return "../../" + value if value.startswith("assets/") else value


def dungeon_page(d, portraits):
    parts = [f'<h1>{esc(d["name"])}</h1>',
             f'<p class="lede">{esc(d["intro"])}</p>',
             '<ul class="dmeta">',
             f'  <li><strong>Nivel</strong> {esc(d["level"])}</li>',
             f'  <li><strong>Zona</strong> {esc(d["zone"])}</li>']
    if d.get("faction"):
        parts.append(f'  <li><strong>Faccción</strong> {esc(d["faction"])}</li>')
    parts.append('</ul>')

    if d.get("image"):
        caption = ("Arte oficial de Blizzard." if d["image"].startswith("assets/dungeons/")
                   else "Mapa del cliente (rótulos originales en inglés).")
        parts.append(f'<figure class="hero"><img src="{sub(d["image"])}" alt="{esc(d["name"])}" '
                     f'width="1009" height="673"><figcaption>{caption}</figcaption></figure>')

    if d.get("access"):
        parts.append(f'<div class="note note-warn"><p><span class="tag">Acceso</span>{esc(d["access"])}</p></div>')

    parts.append('<h2 id="jefes">Los jefes</h2>')
    if d.get("bosses"):
        total = len(d["bosses"])
        for i, boss in enumerate(d["bosses"], 1):
            face = portraits.get(f'{d["key"]}|{boss["name"]}')
            if face:
                portrait = (f'<img class="boss-face" src="{sub(face["file"])}" '
                            f'alt="Retrato de {esc(boss["name"])}" width="160" height="160">')
            else:
                initial = esc(boss["name"].lstrip("¿¡ ")[:1].upper())
                portrait = f'<div class="boss-face emblem" aria-hidden="true">{initial}</div>'
            parts.append(f"""  <section class="boss-sec" id="jefe-{i}">
    {portrait}
    <div class="boss-body">
      <p class="boss-num">Jefe {i} de {total}</p>
      <h3>{esc(boss["name"])}</h3>
      <div class="boss-tip"><span class="tag">Consejo para el sacerdote</span>
        <p>{esc(boss["advice"])}</p></div>
    </div>
  </section>""")
    else:
        parts.append(f'<div class="note note-warn"><p><span class="tag">Sin datos oficiales</span>'
                     f'{esc(d.get("bossNote", "Blizzard no ha publicado la lista de jefes."))}</p></div>')

    parts.append('<h2 id="sacerdote">Cómo afrontarla con el sacerdote</h2>')
    parts.append('<ul class="check">')
    for tip in d.get("tips", []):
        parts.append(f'  <li>{esc(tip)}</li>')
    parts.append('</ul>')

    parts.append("""
<div class="panel">
  <p class="panel-title">Los cuatro deberes de siempre</p>
  <ol class="steps">
    <li><strong>Dispensa antes de curar.</strong> Magia, enfermedad o maldición: quitar es maná que no gastas.</li>
    <li><strong>Renovar a todos</strong> al entrar en el pull; en Forever se acumula y puede hacer crítico.</li>
    <li><strong>Rezo de alivio</strong> en cuanto salga de reutilización, sobre el que va a recibir.</li>
    <li><strong>Fade</strong> al empezar los pulls grandes: en Forever quita el doble de amenaza.</li>
  </ol>
  <p class="footnote">Las diferencias entre Disciplina, Sagrado y Sombras están en
  <a href="../configuraciones.html">Configuraciones</a>: qué talentos llevas y cómo cambia tu rotación.</p>
</div>""")
    return "\n".join(parts)


# ------------------------------------------------------------ battlegrounds

def bg_card(b):
    """Misma tarjeta que las mazmorras, para que las dos secciones casen."""
    if b.get("map"):
        media = f'<img class="dg-img" src="{b["map"]}" alt="" width="400" height="300" loading="lazy">'
    else:
        media = f'<div class="dg-img emblem" aria-hidden="true">{esc(b["name"][:1].upper())}</div>'
    return f"""    <a class="dg-card" href="campos/{b['key']}.html">
      <div class="dg-media">
        {media}
        <span class="dg-scrim" aria-hidden="true"></span>
        <div class="dg-overlay">
          <h3>{esc(b['name'])}</h3>
          <p class="dg-cat">Campo de batalla</p>
        </div>
        <div class="dg-foot">
          <span class="dg-level">{esc(b['size'])}</span>
          <span class="dg-zone">{esc(b['objective'])}</span>
        </div>
      </div>
    </a>"""


def bg_page(b):
    parts = [f'<h1>{esc(b["name"])}</h1>',
             f'<p class="lede">{esc(b["intro"])}</p>',
             '<ul class="dmeta">',
             f'  <li><strong>Tamaño</strong> {esc(b["size"])}</li>',
             f'  <li><strong>Objetivo</strong> {esc(b["objective"])}</li>',
             f'  <li><strong>Niveles</strong> {esc(b["levels"])}</li>',
             '</ul>']
    if b.get("map"):
        parts.append(f'<figure class="hero"><img src="{sub(b["map"])}" alt="Mapa de {esc(b["name"])}" '
                     'width="481" height="321"><figcaption>Mapa del cliente (rótulos originales en inglés).'
                     '</figcaption></figure>')
    parts.append('<h2 id="mapa">Cómo es el mapa</h2>')
    parts.append('<ul>')
    for line in b.get("layout", []):
        parts.append(f'  <li>{esc(line)}</li>')
    parts.append('</ul>')

    parts.append('<h2 id="por-rama">Tu papel con cada configuración</h2>')
    parts.append('<div class="grid">')
    for spec in b.get("specs", []):
        parts.append(
            f'  <div class="card card-{spec["spec"]}">'
            f'<h4><span class="spec spec-{spec["spec"]}">{SPEC_LABEL[spec["spec"]]}</span></h4>'
            f'<p>{esc(spec["text"])}</p></div>')
    parts.append('</div>')

    parts.append('<h2 id="consejos">Consejos de campo</h2>')
    parts.append('<ul class="check">')
    for tip in b.get("tips", []):
        parts.append(f'  <li>{esc(tip)}</li>')
    parts.append('</ul>')
    return "\n".join(parts)


# --------------------------------------------------------------------- main

# The addon target -------------------------------------------------------------

COMMENT_RE = re.compile(r"<!--.*?-->", re.S)
TAG_RE = re.compile(r"<[^>]+>", re.S)
SPACE_RE = re.compile(r"\s+")
# A control byte in a fragment would land inside a Lua string literal and could
# break the loader, so the emitter drops them the way it drops markup.
CONTROL_RE = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]")
PAREN_RE = re.compile(r"\s*\([^)]*\)\s*$")
BLOCK_RE = re.compile(
    r'<(?P<tag>h2|h3|h4|p|li)\b[^>]*>(?P<body>.*?)</(?P=tag)>'
    r'|<div[^>]*class="[^"]*note[^"]*"[^>]*>(?P<note>.*?)</div>',
    re.S | re.I,
)
TAG_TEXT_RE = re.compile(r'<span class="tag">(.*?)</span>', re.S | re.I)

# h4 has no level of its own in the addon, so it reads as a paragraph with weight.
BLOCK_KIND = {"h2": "h2", "h3": "h3", "h4": "p", "p": "p", "li": "li"}

# Values that need escaping before they can sit inside a Lua double-quoted string.
LUA_ESCAPES = (("\\", "\\\\"), ('"', '\\"'), ("\r\n", "\\n"), ("\n", "\\n"), ("\r", ""))


def plain(markup):
    """The text of a fragment, with its markup, comments and spacing removed."""
    text = COMMENT_RE.sub(" ", markup)
    text = TAG_RE.sub(" ", text)
    text = CONTROL_RE.sub(" ", html.unescape(text))
    return SPACE_RE.sub(" ", text).strip()


def fragment_blocks(markup):
    """Reads a hand-written fragment as ordered blocks the addon can paint."""
    blocks = []
    for match in BLOCK_RE.finditer(markup):
        if match.group("note") is not None:
            inner = match.group("note")
            tag = TAG_TEXT_RE.search(inner)
            tag = plain(tag.group(1)) if tag else ""
            text = plain(inner)
            if tag and text.startswith(tag):
                text = text[len(tag):].strip()
            if text:
                blocks.append(("note", tag, text))
            continue
        text = plain(match.group("body"))
        if text:
            blocks.append((BLOCK_KIND[match.group("tag").lower()], "", text))
    return blocks


def lua_str(value):
    text = "" if value is None else str(value)
    for old, new in LUA_ESCAPES:
        text = text.replace(old, new)
    return '"' + text + '"'


def zone_name(zone):
    """The zone as the client reports it: the parenthetical note is ours."""
    return PAREN_RE.sub("", str(zone or "")).strip()


def boss_pairs(bosses):
    """A dungeon boss may be a name or a name with advice."""
    pairs = []
    for boss in bosses or []:
        if isinstance(boss, dict):
            name = plain(str(boss.get("name", "")))
            advice = plain(str(boss.get("advice", "")))
            if name:
                pairs.append((name, advice))
        else:
            name = plain(str(boss))
            if name:
                pairs.append((name, ""))
    return pairs


def lua_place(entry, kind):
    """One dungeon or battleground, emitted as a table."""
    lines = [f'    [{lua_str(entry["key"])}] = {{']
    lines.append(f'      key = {lua_str(entry["key"])},')
    lines.append(f'      kind = {lua_str(kind)},')
    for field in ("name", "level", "zone", "faction"):
        value = entry.get(field)
        if value:
            lines.append(f'      {field} = {lua_str(plain(str(value)))},')
    intro = plain(str(entry.get("intro", "")))
    if intro:
        lines.append(f'      intro = {lua_str(intro)},')
    bosses = boss_pairs(entry.get("bosses"))
    if bosses:
        lines.append('      bosses = {')
        for name, advice in bosses:
            lines.append(f'        {{ name = {lua_str(name)}, advice = {lua_str(advice)} }},')
        lines.append('      },')
    tips = [plain(str(tip)) for tip in entry.get("tips") or []]
    tips = [tip for tip in tips if tip]
    if tips:
        lines.append('      tips = {')
        for tip in tips:
            lines.append(f'        {lua_str(tip)},')
        lines.append('      },')
    lines.append('    },')
    return "\n".join(lines)


def lua_pages(pages):
    lines = ['  pages = {']
    for page in pages:
        body = fragment_blocks(read_text(os.path.join(SOURCE, page["fragment"])))
        lines.append('    {')
        lines.append(f'      key = {lua_str(page["key"])},')
        lines.append(f'      title = {lua_str(page["title"])},')
        lines.append(f'      nav = {lua_str(page["label"])},')
        lines.append('      blocks = {')
        for kind, tag, text in body:
            if kind == "note":
                lines.append(f'        {{ kind = "note", tag = {lua_str(tag)}, text = {lua_str(text)} }},')
            else:
                lines.append(f'        {{ kind = {lua_str(kind)}, text = {lua_str(text)} }},')
        lines.append('      },')
        lines.append('    },')
    lines.append('  },')
    return "\n".join(lines)


def lua_write(site, dungeons, bgs):
    """The guide as data for the addon: one source, a second target."""
    by_zone = {}
    for entry in dungeons + bgs:
        key = entry["key"]
        for candidate in (entry.get("name"), zone_name(entry.get("zone"))):
            if candidate:
                by_zone.setdefault(plain(str(candidate)), key)

    stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d")
    parts = [
        "-- Priest guide data for the PriestGuide addon.",
        "-- Generated by tools/build_wiki.py from tools/wiki/. Do not edit by hand.",
        "",
        "PriestGuideData = {",
        '  version = "1.60.1",',
        f'  generated = "{stamp}",',
        lua_pages(site["pages"]),
        '  dungeons = {',
        "\n".join(lua_place(d, "dungeon") for d in dungeons),
        "  },",
        '  battlegrounds = {',
        "\n".join(lua_place(b, "battleground") for b in bgs),
        "  },",
        '  byZone = {',
        "\n".join(f'    [{lua_str(zone)}] = {lua_str(key)},'
                  for zone, key in sorted(by_zone.items())),
        "  },",
        "}",
        "",
    ]
    text = "\n".join(parts)
    write_text(LUA_OUT, text)
    return len(text)


def main():
    site = load_json("site.json")
    dungeons = load_json("dungeons.json")["dungeons"]
    portraits_path = os.path.join(SOURCE, "boss_portraits.json")
    try:
        portraits = (json.loads(read_text(portraits_path)).get("portraits", {})
                     if os.path.exists(portraits_path) else {})
    except ValueError as error:
        raise SystemExit(f"boss_portraits.json is not valid JSON: {error}") from error
    bgs = load_json("battlegrounds.json")["battlegrounds"]
    registry = spell_registry()
    pages = site["pages"]
    moment = datetime.datetime.now().strftime("%d/%m/%Y")
    stamp = f"Guía del Sacerdote · Wiki v2 · {moment} · {len(pages)} secciones + {len(dungeons)} mazmorras + {len(bgs)} campos"

    try:
        os.makedirs(OUT, exist_ok=True)
    except OSError as error:
        raise SystemExit(f"cannot create {OUT}: {error}") from error

    shutil.copyfile(os.path.join(SOURCE, "wiki.css"), os.path.join(OUT, "wiki.css"))

    # Páginas escritas a mano.
    for page in pages:
        body = read_text(os.path.join(SOURCE, page["fragment"])).strip()
        body = body.replace("<!--DUNGEON_CARDS-->", dungeon_index(dungeons))
        body = body.replace("<!--BG_CARDS-->", "\n".join(bg_card(b) for b in bgs))
        # Las páginas de docs/wiki/ llegan a los assets con un nivel arriba.
        body = body.replace('src="assets/', 'src="../assets/')
        body = linkify(apply_aliases(body), registry, "../")
        crumbs = ('      <span>Portada</span>' if page["key"] == "portada"
                  else '      <a href="index.html">Portada</a> <span aria-hidden="true">›</span> '
                       f'<span>{esc(page["title"])}</span>')
        write_text(os.path.join(OUT, page["file"]),
                   shell(page["title"], page.get("description", "Guía del Sacerdote en WoW: Forever"),
                         page.get("spec_line", "Disciplina · Sagrado · Sombras"), page["key"],
                         page["key"], crumbs, body, "", pages, stamp))

    # Una página por mazmorra.
    for d in dungeons:
        body = linkify(apply_aliases(dungeon_page(d, portraits)), registry, "../../")
        crumbs = ('      <a href="../index.html">Portada</a> <span aria-hidden="true">›</span> '
                  '<a href="../pve-mazmorras.html">Mazmorras</a> '
                  f'<span aria-hidden="true">›</span> <span>{esc(d["name"])}</span>')
        write_text(os.path.join(OUT, "mazmorras", d["key"] + ".html"),
                   shell(f'{d["name"]} · mazmorra', d["intro"], "PvE · ficha de mazmorra",
                         "mazmorra", "mazmorras", crumbs, body, "../", pages, stamp))

    # Una página por campo de batalla.
    for b in bgs:
        body = linkify(apply_aliases(bg_page(b)), registry, "../../")
        crumbs = ('      <a href="../index.html">Portada</a> <span aria-hidden="true">›</span> '
                  '<a href="../pvp-campos.html">JcJ: campos</a> '
                  f'<span aria-hidden="true">›</span> <span>{esc(b["name"])}</span>')
        write_text(os.path.join(OUT, "campos", b["key"] + ".html"),
                   shell(f'{b["name"]} · campo de batalla', b["intro"], "JcJ · ficha de campo",
                         "campo", "pvp-campos", crumbs, body, "../", pages, stamp))

    written = lua_write(site, dungeons, bgs)
    total = sum(os.path.getsize(os.path.join(dp, f))
                for dp, _, files in os.walk(OUT) for f in files)
    print(f"{len(pages)} secciones + {len(dungeons)} mazmorras + {len(bgs)} campos -> {OUT}")
    print(f"{total:,} bytes en total · {len(dungeons) + len(bgs)} páginas generadas desde JSON")
    print(f"{len(pages)} páginas + {len(dungeons)} mazmorras + {len(bgs)} campos -> {LUA_OUT} ({written:,} bytes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
