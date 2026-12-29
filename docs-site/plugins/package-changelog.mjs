import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { PACKAGE_DIRS } from '../packages.mjs';
import { rewriteLink, sourcePath } from './repo-links.mjs';

const repoDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');

/** The section of a `docs/<section>/changelog.md` page with a package, or null. */
export function changelogSection(repoRelative) {
  const section = sourcePath(repoRelative).match(/^docs\/([^/]+)\/changelog\.md$/)?.[1];
  return section && PACKAGE_DIRS[section] ? section : null;
}

/**
 * Appends the package's `CHANGELOG.md` to its changelog page, so the site never
 * holds a copy of it. The page itself only has the title and an introduction.
 */
export default function packageChangelog() {
  const parse = (text) => this.parse(text);
  return (tree, file) => {
    const section = changelogSection(path.relative(repoDir, file.path).split(path.sep).join('/'));
    if (!section) return;
    const source = `${PACKAGE_DIRS[section]}/CHANGELOG.md`;
    const changelog = parse(fs.readFileSync(path.join(repoDir, source), 'utf8'));
    const visit = (node) => {
      if (node.type === 'link' || node.type === 'definition') node.url = rewriteLink(node.url, source);
      node.children?.forEach(visit);
    };
    visit(changelog);
    // The page has its own title.
    tree.children.push(...changelog.children.filter((node) => !(node.type === 'heading' && node.depth === 1)));
  };
}
