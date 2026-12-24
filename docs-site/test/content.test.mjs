import assert from 'node:assert/strict';
import path from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';

import { readPackages } from '../packages.mjs';
import githubAlerts from '../plugins/github-alerts.mjs';

const repoDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');

test('takes package versions from the manifests and omits unknown ones', () => {
  const packages = readPackages(repoDir);
  assert.match(packages.sdk.version, /^\d+\.\d+\.\d+/);
  assert.equal(packages.studio.version, null);
  assert.equal(readPackages(path.join(repoDir, 'missing')).sdk.version, null);
});

test('turns an Important alert into the danger callout and keeps other quotes', () => {
  const quote = (value) => ({
    type: 'blockquote',
    children: [{ type: 'paragraph', children: [{ type: 'text', value }] }],
  });
  const tree = { type: 'root', children: [quote('[!IMPORTANT]\nRead this.'), quote('A quote.')] };
  githubAlerts()(tree);
  assert.deepEqual(
    tree.children.map((node) => [node.type, node.name]),
    [
      ['containerDirective', 'danger'],
      ['blockquote', undefined],
    ],
  );
  assert.equal(tree.children[0].children[0].children[0].value, 'Read this.');
});
