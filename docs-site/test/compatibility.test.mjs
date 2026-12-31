import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';

import { readPackages } from '../packages.mjs';
import { DEFAULT_LOCALE, LOCALES } from '../sections.mjs';

const repoDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const read = (file) => fs.readFileSync(path.join(repoDir, file), 'utf8');

const packages = readPackages(repoDir);
const { escrow } = JSON.parse(read('contracts/deployments/testnet.json'));
const sources = {
  'puls3_sdk_ts/package.json': packages.sdk.version,
  'puls3_cli_ts/package.json': packages.cli.version,
  'puls3_mcp_ts/package.json': packages.mcp.version,
  'contracts/deployments/testnet.json': escrow.crate_version,
  'puls3_server/pubspec.yaml': read('puls3_server/pubspec.yaml').match(/^ {2}serverpod: (\S+)$/m)[1],
};

for (const locale of LOCALES) {
  const setup =
    locale === DEFAULT_LOCALE
      ? 'docs/mcp/setup.md'
      : `docs-site/i18n/${locale}/docusaurus-plugin-content-docs-mcp/current/setup.md`;

  test(`${setup} states the current MCP version`, () => {
    const stated = read(setup).match(/\b\d+\.\d+\.\d+\b/g) ?? [];
    assert.ok(stated.length > 0, `${setup} does not state a version`);
    for (const version of stated) {
      assert.equal(version, packages.mcp.version, `update ${setup} to the version in puls3_mcp_ts/package.json`);
    }
  });

  const page =
    locale === DEFAULT_LOCALE
      ? 'docs/sdk/compatibility.md'
      : `docs-site/i18n/${locale}/docusaurus-plugin-content-docs-sdk/current/compatibility.md`;

  test(`${page} states the current versions`, () => {
    const text = read(page);
    for (const [source, version] of Object.entries(sources)) {
      const row = text.split('\n').find((line) => line.startsWith('|') && line.includes(`(../../${source})`));
      assert.ok(row, `no row names ${source}`);
      assert.equal(row.split('|')[2].trim(), version, `update ${page} to the version in ${source}`);
    }
    assert.ok(text.includes(escrow.contract_id), `${page} does not name the deployed escrow`);
  });
}
