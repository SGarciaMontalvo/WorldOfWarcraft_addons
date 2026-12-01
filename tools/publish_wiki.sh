#!/usr/bin/env bash
# Publica la wiki del sacerdote dentro del lanzador Alexandria.
#
# La fuente de verdad es este repo: docs/wiki (páginas) + docs/assets (iconos y
# mapas). Este script copia ambas cosas a alexandria/public/warcraft/, deja las
# rutas de las imágenes apuntando dentro de esa carpeta y escribe un aviso de
# que el contenido es generado.
#
# Uso, desde la raíz del repo warcraft:
#   tools/publish_wiki.sh             # publica
#   tools/publish_wiki.sh --build     # publica y además compila Alexandria
#
# Después de publicar, Alexandria sirve la wiki en /warcraft/ (Astro copia
# public/ a dist/ y nginx sirve dist/ como raíz del sitio).
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(dirname "$HERE")"
WIKI="$REPO/docs/wiki"
ASSETS="$REPO/docs/assets"
TARGET="${ALEXANDRIA_DIR:-$REPO/../alexandria}/public/warcraft"

if [ ! -d "$WIKI" ]; then
  echo "no encuentro $WIKI: compila antes con python3 tools/build_wiki.py" >&2
  exit 1
fi
if [ ! -d "$(dirname "$TARGET")" ]; then
  echo "no encuentro la carpeta public/ de Alexandria en $(dirname "$TARGET")" >&2
  echo "define ALEXANDRIA_DIR=/ruta/a/alexandria si está en otro sitio" >&2
  exit 1
fi

echo "publicando $WIKI -> $TARGET"
rm -rf "$TARGET"
mkdir -p "$TARGET/assets"
cp -r "$WIKI"/. "$TARGET"/
rm -f "$TARGET/GENERADO.md"
cp -r "$ASSETS/icons" "$TARGET/assets/icons"
cp -r "$ASSETS/maps" "$TARGET/assets/maps"
cp -r "$ASSETS/dungeons" "$TARGET/assets/dungeons"
cp -r "$ASSETS/bosses" "$TARGET/assets/bosses"

# Dentro de Alexandria la wiki vive en /warcraft/ y sus subpáginas en
# /warcraft/mazmorras/ y /warcraft/campos/, así que cada nivel baja una carpeta.
# Primero se marca el nivel más profundo y solo después se recorta: si las dos
# sustituciones van seguidas, la segunda vuelve a recortar lo que ya movió la
# primera y las subpáginas acaban apuntando fuera de su carpeta.
find "$TARGET" -name '*.html' | while read -r page; do
  sed -i -e 's|\.\./\.\./assets/|@@DEEP@@|g' \
         -e 's|\.\./assets/|assets/|g' \
         -e 's|@@DEEP@@|../assets/|g' "$page"
done

cat > "$TARGET/GENERADO.md" <<'TXT'
# Contenido generado — no editar aquí

Esta carpeta se genera desde el repo **warcraft**:

    cd /home/deploy/projects/warcraft
    python3 tools/build_wiki.py      # páginas
    tools/publish_wiki.sh            # copia a alexandria/public/warcraft

Cualquier cambio hecho a mano en estos HTML se pierde en la siguiente
publicación. Edita los fragmentos en `warcraft/tools/wiki/` y vuelve a publicar.

La tarjeta del lanzador está en `alexandria/src/data/apps.ts` (entrada
«Warcraft») y el logo en `alexandria/public/logos/warcraft.png`.
TXT

echo "publicado:"
ls -1 "$TARGET" | sed 's/^/  /'
echo "  assets/icons: $(ls -1 "$TARGET/assets/icons" | wc -l) iconos"
echo "  assets/maps:  $(ls -1 "$TARGET/assets/maps" | wc -l) mapas"

if [ "${1:-}" = "--build" ]; then
  ALEX="$(dirname "$TARGET")/.."
  echo "compilando Alexandria en $ALEX"
  ( cd "$ALEX" && npm run build )
  echo "listo: Alexandria sirve la wiki en /warcraft/"
fi
