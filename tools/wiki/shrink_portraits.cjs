#!/usr/bin/env node
/**
 * Convierte los retratos de jefe (GIF del modelo, ~340 KB) a JPEG de 200 px y
 * reescribe boss_portraits.json para que apunte a los .jpg.
 *
 * Los GIF son demasiado pesados para llevarlos en el repo y en la web: 95 jefes
 * a 340 KB son más de 30 MB. En JPEG de 200 px cada retrato baja a unos 15 KB.
 *
 * Uso, desde la raíz del repo:
 *   node tools/wiki/shrink_portraits.cjs
 *
 * Necesita `sharp`. Si no está instalado en el proyecto, se busca en la caché de
 * npx (es donde vive en este equipo); si no aparece, el script lo dice y sale.
 */
'use strict';

const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..', '..');
const DIR = path.join(ROOT, 'docs', 'assets', 'bosses');
const JSON_FILE = path.join(ROOT, 'tools', 'wiki', 'boss_portraits.json');
const SIZE = 200;

function loadSharp() {
  try {
    return require('sharp');
  } catch {
    const cache = path.join(process.env.HOME || '', '.npm', '_npx');
    if (fs.existsSync(cache)) {
      for (const entry of fs.readdirSync(cache)) {
        const candidate = path.join(cache, entry, 'node_modules', 'sharp');
        if (fs.existsSync(candidate)) {
          return require(candidate);
        }
      }
    }
    console.error('No encuentro sharp. Instálalo con `npm i -D sharp` en el repo.');
    process.exit(1);
  }
}

async function main() {
  const sharp = loadSharp();
  if (!fs.existsSync(DIR)) {
    console.error('No existe ' + DIR + ': ejecuta antes fetch_boss_portraits.py');
    process.exit(1);
  }
  const gifs = fs.readdirSync(DIR).filter((f) => f.endsWith('.gif'));
  let converted = 0;
  let bytes = 0;
  for (const name of gifs) {
    const source = path.join(DIR, name);
    const target = path.join(DIR, name.replace(/\.gif$/, '.jpg'));
    await sharp(source, { pages: 1 })
      .resize(SIZE, SIZE, { fit: 'cover', position: 'centre' })
      .jpeg({ quality: 82, mozjpeg: true })
      .toFile(target);
    bytes += fs.statSync(target).size;
    fs.unlinkSync(source);
    converted += 1;
  }

  if (fs.existsSync(JSON_FILE)) {
    const data = JSON.parse(fs.readFileSync(JSON_FILE, 'utf8'));
    for (const key of Object.keys(data.portraits || {})) {
      data.portraits[key].file = data.portraits[key].file.replace(/\.gif$/, '.jpg');
    }
    fs.writeFileSync(JSON_FILE, JSON.stringify(data, null, 1) + '\n');
  }

  const total = fs.readdirSync(DIR).filter((f) => f.endsWith('.jpg')).length;
  console.log(converted + ' retratos convertidos · ' + total + ' en total · ' +
              Math.round(bytes / 1024) + ' KB de JPEG');
}

main().catch((error) => {
  console.error(error.message);
  process.exit(1);
});
