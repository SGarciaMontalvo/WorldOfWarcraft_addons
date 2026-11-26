#!/usr/bin/env python3
"""Build the Priest wiki for WoW: Forever.

The wiki is a set of pages with one shared skin and one shared asset folder:

    tools/wiki/*.html      body fragments, one per page (the only thing to edit)
    tools/wiki/site.json   page order, titles and navigation labels
    docs/wiki/assets/      shared CSS, spell icons and battleground maps
    docs/wiki/*.html       generated pages

Run from the repository root:

    python3 tools/build_wiki.py

Every page gets the same header, navigation, breadcrumb and footer, so a change
to the shell happens once. Fragments are plain HTML; the builder only wraps them.
"""

import datetime
import html
import json
import os
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, "tools", "wiki")
SITE_FILE = os.path.join(SOURCE, "site.json")
ASSETS_IN = os.path.join(ROOT, "docs", "assets")
OUT = os.path.join(ROOT, "docs", "wiki")
ASSETS_OUT = os.path.join(OUT, "assets")

SHELL = """<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title} · Guía del Sacerdote · WoW: Forever</title>
<meta name="description" content="{description}">
<link rel="stylesheet" href="wiki.css">
</head>
<body class="page-{key}">
<a class="skip" href="#contenido">Saltar al contenido</a>

<header class="topbar">
  <div class="brand">
    <img class="brand-icon" src="../assets/icons/shadowform.jpg" alt="" width="34" height="34">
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
  <p><a href="fuentes.html">Fuentes y créditos</a> · <a href="index.html">Volver a la portada</a></p>
</footer>
</body>
</html>
"""


def read_text(path):
    try:
        with open(path, encoding="utf-8") as handle:
            return handle.read()
    except OSError as error:
        raise SystemExit(f"cannot read {path}: {error}") from error


def write_text(path, text):
    try:
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(text)
    except OSError as error:
        raise SystemExit(f"cannot write {path}: {error}") from error


def copy_tree(source, target):
    try:
        if os.path.isdir(target):
            shutil.rmtree(target)
        shutil.copytree(source, target)
    except OSError as error:
        raise SystemExit(f"cannot copy {source} to {target}: {error}") from error


def count_files(path):
    try:
        return len(os.listdir(path))
    except OSError:
        return 0


def build_toc(body):
    """Contents list from the h2 ids the fragment declares."""
    items = []
    for line in body.splitlines():
        if line.startswith("<h2 id="):
            marker = line.split("<h2 id=\"", 1)[1]
            anchor = marker.split('"', 1)[0]
            label = marker.split(">", 1)[1].split("</h2>", 1)[0]
            label = label.replace("<span", " ").split("<")[0].strip()
            items.append((anchor, label))
    if not items:
        return '    <p class="side-empty">Página breve.</p>'
    return "\n".join(f'    <a href="#{a}">{html.escape(t)}</a>' for a, t in items)


def main():
    try:
        site = json.loads(read_text(SITE_FILE))
    except ValueError as error:
        raise SystemExit(f"site.json is not valid JSON: {error}") from error
    pages = site["pages"]
    moment = datetime.datetime.now().strftime("%d/%m/%Y")

    try:
        os.makedirs(OUT, exist_ok=True)
    except OSError as error:
        raise SystemExit(f"cannot create {OUT}: {error}") from error

    write_text(os.path.join(OUT, "wiki.css"), read_text(os.path.join(SOURCE, "wiki.css")))

    built = []
    for page in pages:
        site["_current"] = page["key"]
        page_nav = "\n".join(
            f'    <a href="{other["file"]}"'
            + (' class="current" aria-current="page"' if other["key"] == page["key"] else "")
            + f'>{other["label"]}</a>'
            for other in pages
        )
        body = read_text(os.path.join(SOURCE, page["fragment"])).strip()
        # Las imágenes viven en un único almacén: docs/assets (una copia por archivo en el repo).
        body = body.replace('src="assets/', 'src="../assets/')
        output = SHELL.format(
            title=page["title"],
            description=page.get("description", "Guía del Sacerdote en WoW: Forever"),
            spec_line=page.get("spec_line", "Disciplina · Sagrado · Sombras"),
            key=page["key"],
            nav=page_nav,
            toc=build_toc(body),
            crumbs=('      <span>Portada</span>' if page["key"] == "portada"
                    else '      <a href="index.html">Portada</a> <span aria-hidden="true">›</span> '
                         f'<span>{page["title"]}</span>'),
            body=body,
            stamp=f"Guía del Sacerdote · Wiki v1 · {moment} · {len(pages)} páginas",
        )
        write_text(os.path.join(OUT, page["file"]), output)
        built.append((page["file"], len(output), len(body)))

    print(f"{'página':<28} {'salida':>10}  {'cuerpo':>9}")
    for name, size, body_size in built:
        print(f"{name:<28} {size:>9,}B {body_size:>8,}B")
    print(f"\n{len(built)} páginas -> {OUT}")
    icons = count_files(os.path.join(ASSETS_IN, "icons"))
    maps = count_files(os.path.join(ASSETS_IN, "maps"))
    print(f"assets compartidos: {icons} iconos, {maps} mapas (docs/assets)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
