import assert from 'node:assert/strict';
import test from 'node:test';

import { rewriteLink } from '../plugins/repo-links.mjs';

const github = 'https://github.com/Zer0-Knowledge-Hack/puls3';

test('keeps external links, anchors and links inside the same section', () => {
  for (const url of ['https://puls3.org/', '#run-it', 'sessions.md#sign-in']) {
    assert.equal(rewriteLink(url, 'docs/sdk/quickstart.md'), url);
  }
});

test('turns a link to another published section into a site route', () => {
  assert.equal(
    rewriteLink('../cli/reference.md#wallet-session', 'docs/sdk/sessions.md'),
    '/cli/reference#wallet-session',
  );
});

test('points links outside the published folders to GitHub', () => {
  assert.equal(
    rewriteLink('../infra/secrets.md', 'docs/cli/quickstart.md'),
    `${github}/blob/main/docs/infra/secrets.md`,
  );
  assert.equal(
    rewriteLink('../../puls3_sdk_ts/', 'docs/mcp/setup.md'),
    `${github}/tree/main/puls3_sdk_ts`,
  );
});

test('resolves the links of a translated page like the English page', () => {
  const translated = 'docs-site/i18n/es/docusaurus-plugin-content-docs-sdk/current/sessions.md';
  assert.equal(rewriteLink('quickstart.md', translated), 'quickstart.md');
  assert.equal(
    rewriteLink('../infra/secrets.md', translated),
    `${github}/blob/main/docs/infra/secrets.md`,
  );
});

test('fails on a link to a file that does not exist', () => {
  assert.throws(() => rewriteLink('../infra/missing.md', 'docs/cli/quickstart.md'), /Broken link/);
});
