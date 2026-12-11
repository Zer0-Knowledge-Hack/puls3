import assert from 'node:assert/strict';
import os from 'node:os';
import test from 'node:test';

import { readPackages } from '../packages.mjs';

test('reads the package versions from any working directory', () => {
  const previous = process.cwd();
  process.chdir(os.tmpdir());
  try {
    const { sdk, cli, mcp } = readPackages();
    for (const { version } of [sdk, cli, mcp]) assert.match(version, /^\d+\.\d+\.\d+/);
  } finally {
    process.chdir(previous);
  }
});
