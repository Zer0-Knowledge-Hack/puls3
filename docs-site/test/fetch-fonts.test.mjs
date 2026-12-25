import assert from 'node:assert/strict';
import test from 'node:test';

import { download } from '../scripts/fetch-fonts.mjs';

const url = 'https://example.com/font.ttf';

/** Answers with each of [answers] in turn, and records the calls and the waits. */
function network(...answers) {
  const calls = [];
  const waits = [];
  return {
    calls,
    waits,
    options: {
      fetch: async (requested) => {
        calls.push(requested);
        const answer = answers[Math.min(calls.length, answers.length) - 1];
        if (answer instanceof Error) throw answer;
        return new Response(answer === 200 ? 'font' : 'error', { status: answer });
      },
      wait: async (ms) => waits.push(ms),
    },
  };
}

test('a download that works is requested once', async () => {
  const { calls, waits, options } = network(200);
  assert.equal((await download(url, options)).toString(), 'font');
  assert.deepEqual(calls, [url]);
  assert.deepEqual(waits, []);
});

test('a temporary failure is tried again, waiting longer each time', async () => {
  const { calls, waits, options } = network(503, 429, new TypeError('fetch failed'), 200);
  assert.equal((await download(url, options)).toString(), 'font');
  assert.equal(calls.length, 4);
  assert.deepEqual(waits, [2000, 4000, 8000]);
});

test('it gives up after five attempts and names the last failure', async () => {
  const { calls, options } = network(503);
  await assert.rejects(download(url, options), /Could not download https:\/\/example\.com\/font\.ttf: HTTP 503/);
  assert.equal(calls.length, 5);
});

test('a network error that lasts names its cause', async () => {
  const { calls, options } = network(new TypeError('fetch failed'));
  await assert.rejects(download(url, options), /Could not download .*: fetch failed/);
  assert.equal(calls.length, 5);
});

test('a missing file is not tried again', async () => {
  const { calls, options } = network(404);
  await assert.rejects(download(url, options), /HTTP 404/);
  assert.equal(calls.length, 1);
});
