// The translation checks of the docs site. A missing page or a differing code
// block fails; a page whose English text changed after its translation is only
// reported. `i18n/pending.json` lists the pages whose translation is not written
// yet; it only shrinks. Generated references have no translation.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

import { DEFAULT_LOCALE, GENERATED_PAGES, LOCALES, SECTIONS } from '../sections.mjs';

const repoDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');

const read = (file) => fs.readFileSync(file, 'utf8').replace(/\r\n/g, '\n');
const readJson = (file) => (fs.existsSync(file) ? JSON.parse(read(file)) : {});
const hash = (text) => crypto.createHash('sha256').update(text).digest('hex').slice(0, 16);

/** The fenced code blocks of a markdown page, with their info strings. */
export function codeBlocks(markdown) {
  const blocks = [];
  let open;
  for (const line of markdown.split('\n')) {
    const text = line.replace(/^(?:\s*>)*\s*/, '');
    const fence = text.match(/^(`{3,}|~{3,})(.*)$/);
    if (!open) {
      if (fence) open = { fence: fence[1], indent: line.length - line.trimStart().length, lines: [fence[2].trim()] };
    } else if (fence && fence[1].startsWith(open.fence) && !fence[2].trim()) {
      blocks.push(open.lines.join('\n'));
      open = undefined;
    } else {
      open.lines.push(line.slice(Math.min(open.indent, line.length - line.trimStart().length)));
    }
  }
  if (open) blocks.push(open.lines.join('\n'));
  return blocks;
}

function englishPages(root) {
  return SECTIONS.flatMap((section) => {
    const dir = path.join(root, 'docs', section);
    if (!fs.existsSync(dir)) return [];
    return fs
      .readdirSync(dir, { recursive: true })
      .map((file) => file.split(path.sep).join('/'))
      .filter((file) => file.endsWith('.md'))
      .sort()
      .map((file) => ({ id: `${section}/${file}`, section, file }))
      .filter(({ id }) => !GENERATED_PAGES.includes(id.slice(0, -'.md'.length)));
  });
}

const translationPath = (root, locale, { section, file }) =>
  path.join(root, 'docs-site/i18n', locale, `docusaurus-plugin-content-docs-${section}`, 'current', file);

/**
 * Checks every configured locale. With `record`, stores the hash of the English
 * source of each translated page, which clears its "changed" report.
 */
export function checkTranslations(root = repoDir, { record = false } = {}) {
  const errors = [];
  const reports = [];
  const pending = readJson(path.join(root, 'docs-site/i18n/pending.json'));
  const pages = englishPages(root);
  for (const locale of LOCALES.filter((value) => value !== DEFAULT_LOCALE)) {
    const hashesFile = path.join(root, 'docs-site/i18n', locale, 'sources.json');
    const hashes = readJson(hashesFile);
    const waiting = new Set(pending[locale] ?? []);
    for (const page of pages) {
      const translated = translationPath(root, locale, page);
      const name = `${locale}: ${page.id}`;
      if (!fs.existsSync(translated)) {
        if (waiting.has(page.id)) reports.push(`${name} is waiting for its translation`);
        else errors.push(`${name} has no translation`);
        continue;
      }
      if (waiting.has(page.id)) errors.push(`${name} is translated: remove it from i18n/pending.json`);
      const english = read(path.join(root, 'docs', page.id));
      if (JSON.stringify(codeBlocks(english)) !== JSON.stringify(codeBlocks(read(translated)))) {
        errors.push(`${name} has code blocks that differ from the English page`);
      }
      if (record) hashes[page.id] = hash(english);
      else if (hashes[page.id] !== hash(english))
        reports.push(`${name}: the English page changed after the translation`);
    }
    for (const id of waiting) {
      if (!pages.some((page) => page.id === id))
        errors.push(`${locale}: ${id} in i18n/pending.json is not an English page`);
    }
    if (record) fs.writeFileSync(hashesFile, `${JSON.stringify(hashes, null, 2)}\n`);
  }
  return { errors, reports };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const { errors, reports } = checkTranslations(repoDir, { record: process.argv.includes('--record') });
  for (const report of reports) console.log(`note: ${report}`);
  for (const error of errors) console.error(`error: ${error}`);
  process.exitCode = errors.length ? 1 : 0;
}
