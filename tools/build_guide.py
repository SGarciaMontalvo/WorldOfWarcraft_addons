#!/usr/bin/env python3
"""Build the single-file version of the Shadow Priest guide.

Reads the editable template (``tools/templates/guia-jcj.template.html``),
which points at the images under ``docs/assets/``, and writes
``docs/Guia-JcJ-Sacerdote-de-las-Sombras.html`` with every icon and map embedded as a
base64 ``data:`` URI. The result is one self-contained file: copy it anywhere,
double click it, no ``assets`` folder needed and no network access.

    python3 tools/build_guide.py

The template stays readable and diff-friendly; only the generated file carries
the ~700 KB of image data. Edit the template, never the generated file.
"""

import base64
import datetime
import hashlib
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEMPLATE = os.path.join(ROOT, "tools", "templates", "guia-jcj.template.html")
OUTPUT = os.path.join(ROOT, "docs", "Guia-JcJ-Sacerdote-de-las-Sombras.html")

MIME = {".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".png": "image/png", ".svg": "image/svg+xml"}

# src="assets/..." (relative to docs/), with an optional ./ or ../ prefix.
LOCAL_SRC = re.compile(r'src="((?:\.\./)*(?:docs/)?assets/[^"]+)"')



def build_stamp(template_text):
    """A visible stamp so any copy can be identified at a glance."""
    digest = hashlib.sha256(template_text.encode("utf-8")).hexdigest()[:8]
    moment = datetime.datetime.now().strftime("%d/%m/%Y %H:%M")
    return (
        f"Versión 3 · compilada el {moment} · build {digest} · "
        "58 imágenes incrustadas · si esta línea no aparece, el archivo está obsoleto"
    )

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


def data_uri(relative_path):
    """Turn docs/<relative_path> into a base64 data URI."""
    base = os.path.join(ROOT, "docs")
    full = os.path.normpath(os.path.join(base, relative_path))
    try:
        inside = os.path.commonpath([base, full]) == base
    except ValueError:
        inside = False
    if not inside:
        raise SystemExit(f"refusing an image outside docs/: {relative_path}")
    extension = os.path.splitext(full)[1].lower()
    mime = MIME.get(extension)
    if mime is None:
        raise SystemExit(f"unsupported image type: {relative_path}")
    try:
        with open(full, "rb") as handle:
            payload = handle.read()
    except OSError as error:
        raise SystemExit(f"missing image {relative_path}: {error}") from error
    if not payload:
        raise SystemExit(f"empty image: {relative_path}")
    return f"data:{mime};base64,{base64.b64encode(payload).decode('ascii')}"


def main():
    template = read_text(TEMPLATE)
    seen = {}
    total_raw = 0

    def replace(match):
        nonlocal total_raw
        relative = match.group(1).replace("../", "")
        if relative.startswith("docs/"):
            relative = relative[len("docs/"):]
        if relative not in seen:
            seen[relative] = data_uri(relative)
            total_raw += os.path.getsize(os.path.join(ROOT, "docs", relative))
        return f'src="{seen[relative]}"'

    output = LOCAL_SRC.sub(replace, template)
    output = output.replace("{{BUILD_STAMP}}", build_stamp(template))

    # Only attributes matter: the prose legitimately mentions docs/assets/ in the credits.
    referenced = [value for value in re.findall(r'(?:src|href)="([^"]*)"', output) if "assets/" in value]
    referenced += [value for value in re.findall(r'url\(([^)]+)\)', output) if "assets/" in value]
    if referenced:
        raise SystemExit("these images were not embedded: " + ", ".join(sorted(set(referenced))))

    write_text(OUTPUT, output)

    print(f"template : {os.path.relpath(TEMPLATE, ROOT)} ({len(template):,} bytes)")
    print(f"imagenes : {len(seen)} embebidas, {total_raw:,} bytes en origen")
    for relative in sorted(seen):
        print(f"           {relative}")
    print(f"salida   : {os.path.relpath(OUTPUT, ROOT)} ({len(output):,} bytes)")
    print("\nUn solo archivo: no necesita la carpeta assets, ni internet.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
