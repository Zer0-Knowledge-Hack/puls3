import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { REPOSITORY_URL, SECTIONS } from '../sections.mjs';

const siteDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const repoDir = path.resolve(siteDir, '..');

const toPosix = (value) => value.split(path.sep).join('/');

/**
 * Returns the repository path of the English source of a doc. Translated pages
 * live under `docs-site/i18n/<locale>/` but their relative links are written
 * as in the English page.
 */
export function sourcePath(repoRelative) {
  const match = repoRelative.match(
    /^docs-site\/i18n\/[^/]+\/docusaurus-plugin-content-docs-([^/]+)\/current\/(.+)$/,
  );
  return match ? `docs/${match[1]}/${match[2]}` : repoRelative;
}

/**
 * Rewrites one relative link of a published doc. Links inside the same section
 * stay as they are (Docusaurus resolves them), links to another published
 * section become site routes, and links to anything else in the repository
 * point to GitHub, so the markdown files keep working on github.com unchanged.
 */
export function rewriteLink(url, fromFile, exists = fs.statSync) {
  if (/^([a-z][a-z0-9+.-]*:|\/|#)/i.test(url)) return url;
  const [target, hash] = url.split('#');
  const from = sourcePath(fromFile);
  const resolved = path.posix.normalize(
    path.posix.join(path.posix.dirname(from), decodeURI(target)),
  );
  const suffix = hash === undefined ? '' : `#${hash}`;
  const section = SECTIONS.find((id) => resolved.startsWith(`docs/${id}/`));

  if (section && resolved.endsWith('.md')) {
    if (from.startsWith(`docs/${section}/`)) return url;
    const page = resolved.slice(`docs/${section}/`.length, -'.md'.length);
    return `/${section}/${page}${suffix}`;
  }

  let stats;
  try {
    stats = exists(path.join(repoDir, resolved));
  } catch {
    throw new Error(`Broken link "${url}" in ${fromFile}: ${resolved} does not exist.`);
  }
  const kind = stats.isDirectory() ? 'tree' : 'blob';
  return `${REPOSITORY_URL}/${kind}/main/${resolved.replace(/\/$/, '')}${suffix}`;
}

export default function repoLinks() {
  return (tree, file) => {
    const fromFile = toPosix(path.relative(repoDir, file.path));
    const visit = (node) => {
      if (node.type === 'link' || node.type === 'definition') {
        node.url = rewriteLink(node.url, fromFile);
      }
      node.children?.forEach(visit);
    };
    visit(tree);
  };
}
