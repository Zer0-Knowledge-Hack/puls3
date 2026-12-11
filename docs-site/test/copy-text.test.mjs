import assert from 'node:assert/strict';
import test from 'node:test';

import copyText from '../src/components/copyText.mjs';

test('writes the text and reports success', async () => {
  const written = [];
  assert.equal(await copyText('npm ci', { writeText: async (text) => written.push(text) }), true);
  assert.deepEqual(written, ['npm ci']);
});

test('reports a denied or missing clipboard instead of rejecting', async () => {
  assert.equal(await copyText('x', { writeText: () => Promise.reject(new Error('denied')) }), false);
  assert.equal(await copyText('x', null), false);
});
