import assert from 'node:assert/strict';
import test from 'node:test';

import copyText from '../src/components/copyText.mjs';

test('writes the text via clipboard.writeText and skips fallback on success', async () => {
  const written = [];
  let fallbackCalled = false;
  const ok = await copyText(
    'npm ci',
    { writeText: async (text) => written.push(text) },
    () => {
      fallbackCalled = true;
      return true;
    },
  );
  assert.equal(ok, true);
  assert.deepEqual(written, ['npm ci']);
  assert.equal(fallbackCalled, false);
});

test('falls back when clipboard.writeText rejects and reports fallback result', async () => {
  const fallbackCalls = [];
  const ok = await copyText(
    'npm ci',
    { writeText: () => Promise.reject(new Error('denied')) },
    (text) => {
      fallbackCalls.push(text);
      return true;
    },
  );
  assert.equal(ok, true);
  assert.deepEqual(fallbackCalls, ['npm ci']);
});

test('falls back when navigator.clipboard is unavailable', async () => {
  const fallbackCalls = [];
  const ok = await copyText('npm ci', undefined, (text) => {
    fallbackCalls.push(text);
    return true;
  });
  assert.equal(ok, true);
  assert.deepEqual(fallbackCalls, ['npm ci']);
});

test('returns false without rejecting when both clipboard and fallback fail', async () => {
  assert.equal(
    await copyText(
      'x',
      { writeText: () => Promise.reject(new Error('denied')) },
      () => false,
    ),
    false,
  );
  assert.equal(
    await copyText('x', null, () => {
      throw new Error('execCommand failed');
    }),
    false,
  );
  assert.equal(await copyText('x', null), false);
});
