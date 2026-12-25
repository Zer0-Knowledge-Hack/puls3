// Downloads the OFL fonts that are not versioned, from a pinned commit of
// google/fonts, into .fonts/. Every file is checked against its sha256, and a
// file that is already there and matches is not downloaded again.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { setTimeout as sleep } from 'node:timers/promises';

const SOURCE = 'https://raw.githubusercontent.com/google/fonts/4662aa00aa3cbe69de11428b65ead922c2ab9683/ofl';

const FILES = {
  manrope: {
    'Manrope[wght].ttf': '3ae11c49db0455a3cc33e37d380f20fdb8c7f8b41dc07625c177e3d87a9d6ae6',
    'OFL.txt': '58172e0c0fac2cda8a37b348164bb55e44b0e69051e557e92b1d3f6910141f7b',
  },
  unbounded: {
    'Unbounded[wght].ttf': '323b511be380c8d474ef030686b71aedde501f8d9cd46da558b7c40454372c3f',
    'OFL.txt': '31e5d4e83955e7103c34570dd49b0570ef490800bd65b42923c0dd02445263b3',
  },
  jetbrainsmono: {
    'JetBrainsMono[wght].ttf': '48715a42ec242c21e9f02692891e147d022299a52e48d5e413e1a942193ffeda',
    'OFL.txt': 'b2fe5e8987594e9ffd1d2ca52a2f5d73eb8335243893c5d6254b5ad69269591d',
  },
};

const digest = (data) => crypto.createHash('sha256').update(data).digest('hex');

const ATTEMPTS = 5;

/**
 * Downloads [url]. GitHub sometimes answers 503 for a few seconds, so a network
 * error, a 429 or a 5xx is tried again, waiting 2, 4, 8 and 16 seconds.
 */
export async function download(url, { fetch = globalThis.fetch, wait = sleep } = {}) {
  for (let attempt = 1; ; attempt++) {
    let failure;
    let temporary = true;
    try {
      const response = await fetch(url);
      if (response.ok) return Buffer.from(await response.arrayBuffer());
      failure = `HTTP ${response.status}`;
      temporary = response.status === 429 || response.status >= 500;
    } catch (error) {
      failure = error.message;
    }
    if (!temporary || attempt === ATTEMPTS) throw new Error(`Could not download ${url}: ${failure}`);
    await wait(1000 * 2 ** attempt);
  }
}

export async function fetchFonts(siteDir) {
  for (const [family, files] of Object.entries(FILES)) {
    for (const [name, sha256] of Object.entries(files)) {
      const target = path.join(siteDir, '.fonts', family, name);
      if (fs.existsSync(target) && digest(fs.readFileSync(target)) === sha256) continue;
      const url = `${SOURCE}/${family}/${encodeURIComponent(name)}`;
      const data = await download(url);
      if (digest(data) !== sha256) throw new Error(`Unexpected content in ${url}`);
      fs.mkdirSync(path.dirname(target), { recursive: true });
      fs.writeFileSync(target, data);
    }
  }
}
