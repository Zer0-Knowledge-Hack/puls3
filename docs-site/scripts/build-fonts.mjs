// Converts the OFL fonts to woff2 under static/fonts/ and copies each
// family's license next to it, so the site serves every font itself.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import wawoff2 from 'wawoff2';

import { FONTS } from '../fonts.mjs';
import { fetchFonts } from './fetch-fonts.mjs';

const siteDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

await fetchFonts(siteDir);

for (const font of FONTS) {
  const target = path.join(siteDir, 'static', font.url);
  const source = path.join(siteDir, font.source);
  fs.mkdirSync(path.dirname(target), { recursive: true });
  fs.writeFileSync(target, await wawoff2.compress(fs.readFileSync(source)));
  fs.copyFileSync(
    path.join(path.dirname(source), 'OFL.txt'),
    path.join(path.dirname(target), 'OFL.txt'),
  );
}
