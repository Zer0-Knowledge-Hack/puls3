import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import test from 'node:test';

const root = new URL('../src/', import.meta.url);

function sources(dir) {
  return readdirSync(dir, { withFileTypes: true }).flatMap((entry) => {
    const path = join(dir.pathname ?? dir, entry.name);
    return entry.isDirectory() ? sources(path) : /\.(js|jsx|mjs)$/.test(entry.name) ? [path] : [];
  });
}

// Only Docusaurus's <Link> resolves the pathname:// protocol. A plain <a>
// ships it as is and the link is broken in the built site.
test('plain anchors never use the pathname:// protocol', () => {
  const offenders = sources(new URL(root).pathname.replace(/^\/([A-Za-z]:)/, '$1')).filter((file) =>
    /<a\b[^>]*href=["']pathname:\/\//.test(readFileSync(file, 'utf8')),
  );
  assert.deepEqual(offenders, []);
});
