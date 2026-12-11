import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { describe, test } from 'node:test';

import { ExitCodes } from '../src/cli.js';
import { anthropic, anthropicOk, cloudflare, manifest, puls3, workersAiOk, type PulsOptions } from './support.js';

const withManifest = (doc: Record<string, unknown> = manifest()) => ({ 'agent.json': JSON.stringify(doc) });

function run(args: string[], options: PulsOptions = {}) {
  return puls3(['run', ...args], { environment: cloudflare, files: withManifest(), ...options });
}

function body(ran: Awaited<ReturnType<typeof run>>): Record<string, unknown> {
  assert.equal(ran.requests.length, 1);
  return JSON.parse(String(ran.requests[0]!.init.body)) as Record<string, unknown>;
}

describe('run: manifest', () => {
  test('never opens the puls3 server', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'x']);
    assert.equal(ran.code, ExitCodes.ok, ran.err);
    assert.equal(ran.connected.length, 0);
  });

  test('a manifest file that does not exist exits 66', async () => {
    const ran = await run(['--manifest', 'nope.json', '--input', 'x']);
    assert.equal(ran.code, ExitCodes.noInput);
    assert.match(ran.err, /^error: ManifestUnreadable: /);
    assert.match(ran.err, /nope\.json/);
    assert.equal(ran.requests.length, 0);
  });

  test('a manifest that is not JSON exits 65', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'x'], { files: { 'agent.json': '{oops' } });
    assert.equal(ran.code, ExitCodes.invalidData);
    assert.match(ran.err, /^error: InvalidManifest: agent\.json is not JSON: /);
  });

  test('an invalid manifest lists every broken rule and exits 65', async () => {
    const doc = manifest();
    delete doc['name'];
    delete doc['system_prompt'];
    const ran = await run(['--manifest', 'agent.json', '--input', 'x'], { files: withManifest(doc) });
    assert.equal(ran.code, ExitCodes.invalidData);
    assert.match(ran.err, /^error: InvalidManifest: invalid agent manifest: /);
    assert.match(ran.err, /name is required/);
    assert.match(ran.err, /system prompt/);
    assert.equal(ran.requests.length, 0);
  });

  test('a model outside the deploy policy is refused before any call', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'x'], {
      files: withManifest(manifest({ modelId: '@cf/some/other-model' })),
    });
    assert.equal(ran.code, ExitCodes.invalidData);
    assert.match(ran.err, /the model is not allowed/);
    assert.equal(ran.requests.length, 0);
  });

  test('a deployed manifest with schema and version also runs', async () => {
    const doc = { schema: 'puls3.agent-manifest/v1', version: 3, ...manifest() };
    const ran = await run(['--manifest', 'agent.json', '--input', 'x'], { files: withManifest(doc) });
    assert.equal(ran.code, ExitCodes.ok, ran.err);
  });

  test('the manifest can be given as the only positional argument', async () => {
    const ran = await run(['agent.json', '--input', 'x']);
    assert.equal(ran.code, ExitCodes.ok, ran.err);
  });

  test('the example manifest in example/ is valid', async () => {
    const example = readFileSync('example/soroban_pre_audit.json', 'utf8');
    const ran = await run(['--manifest', 'm.json', '--input', 'x'], { files: { 'm.json': example } });
    assert.equal(ran.code, ExitCodes.ok, ran.err);
  });
});

describe('run: input', () => {
  test('no input is a usage error', async () => {
    const ran = await run(['--manifest', 'agent.json']);
    assert.equal(ran.code, ExitCodes.usage);
    assert.match(ran.err, /^error: Usage: /);
  });

  test('--input and --input-file together are a usage error', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'x', '--input-file', 'in.txt']);
    assert.equal(ran.code, ExitCodes.usage);
  });

  test('no manifest is a usage error', async () => {
    const ran = await run(['--input', 'x']);
    assert.equal(ran.code, ExitCodes.usage);
    assert.match(ran.err, /^error: Usage: /);
  });

  test('--input-file reads the input from a file', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input-file', 'in.txt'], {
      files: { ...withManifest(), 'in.txt': 'from a file' },
    });
    assert.equal(ran.code, ExitCodes.ok, ran.err);
    assert.equal((body(ran)['messages'] as { content: string }[])[1]!.content, 'from a file');
  });

  test('an input file that does not exist exits 66', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input-file', 'missing.txt']);
    assert.equal(ran.code, ExitCodes.noInput);
    assert.match(ran.err, /^error: InputUnreadable: /);
  });

  for (const args of [
    ['--input', '-'],
    ['--input-file', '-'],
  ]) {
    test(`${args.join(' ')} reads the input from stdin`, async () => {
      const ran = await run(['--manifest', 'agent.json', ...args], { stdin: 'from stdin' });
      assert.equal(ran.code, ExitCodes.ok, ran.err);
      assert.equal((body(ran)['messages'] as { content: string }[])[1]!.content, 'from stdin');
    });
  }

  test('input over input.max_chars exits 65 before any model call', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'abcdef'], {
      files: withManifest(manifest({ inputMaxChars: 5 })),
      environment: {},
    });
    assert.equal(ran.code, ExitCodes.invalidData);
    assert.equal(ran.err, 'error: InputTooLong: the input is 6 characters; the manifest allows 5\n');
    assert.equal(ran.requests.length, 0);
  });

  test('input at input.max_chars, counted in code points, runs', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', '😀😀😀😀😀'], {
      files: withManifest(manifest({ inputMaxChars: 5 })),
    });
    assert.equal(ran.code, ExitCodes.ok, ran.err);
  });
});

describe('run: credentials', () => {
  test('workers-ai without Cloudflare credentials exits 78', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'x'], { environment: {} });
    assert.equal(ran.code, ExitCodes.missingCredential);
    assert.match(ran.err, /^error: MissingCredential: /);
    assert.match(ran.err, /CLOUDFLARE_ACCOUNT_ID/);
    assert.match(ran.err, /CLOUDFLARE_API_TOKEN/);
    assert.equal(ran.requests.length, 0);
  });

  test('only the missing variable is named, never the value of the other', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'x'], {
      environment: { CLOUDFLARE_ACCOUNT_ID: 'acct123' },
    });
    assert.match(ran.err, /CLOUDFLARE_API_TOKEN/);
    assert.doesNotMatch(ran.err, /acct123/);
  });

  test('anthropic without ANTHROPIC_API_KEY exits 78', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'x'], {
      files: withManifest(manifest({ provider: 'anthropic', modelId: 'claude-sonnet-5-5' })),
      environment: {},
    });
    assert.equal(ran.code, ExitCodes.missingCredential);
    assert.match(ran.err, /ANTHROPIC_API_KEY/);
  });
});

describe('run: providers', () => {
  test('workers-ai posts the system prompt, input and max_tokens', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'fn a() {}']);
    assert.equal(ran.code, ExitCodes.ok, ran.err);
    const request = ran.requests[0]!;
    assert.equal(request.init.method, 'POST');
    assert.equal(
      request.url,
      'https://api.cloudflare.com/client/v4/accounts/acct123/ai/run/@cf/meta/llama-3.3-70b-instruct-fp8-fast',
    );
    assert.equal((request.init.headers as Record<string, string>)['authorization'], 'Bearer cf-secret-token');
    assert.deepEqual(body(ran), {
      messages: [
        { role: 'system', content: 'You are a Soroban security reviewer. Find the bugs.' },
        { role: 'user', content: 'fn a() {}' },
      ],
      max_tokens: 4096,
    });
  });

  test('workers-ai max_tokens is output.max_chars below the ceiling', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'x'], {
      files: withManifest(manifest({ outputMaxChars: 500 })),
    });
    assert.equal(body(ran)['max_tokens'], 500);
  });

  test('anthropic posts to the Messages API with the key header', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'fn a() {}'], {
      files: withManifest(manifest({ provider: 'anthropic', modelId: 'claude-sonnet-5-5' })),
      environment: anthropic,
      respond: () => anthropicOk('looks fine'),
    });
    assert.equal(ran.code, ExitCodes.ok, ran.err);
    const request = ran.requests[0]!;
    assert.equal(request.url, 'https://api.anthropic.com/v1/messages');
    const headers = request.init.headers as Record<string, string>;
    assert.equal(headers['x-api-key'], 'sk-ant-secret');
    assert.equal(headers['anthropic-version'], '2023-06-01');
    assert.equal(headers['anthropic-beta'], 'server-side-fallback-2026-07-01');
    assert.deepEqual(body(ran), {
      model: 'claude-sonnet-5-5',
      max_tokens: 10_000,
      system: 'You are a Soroban security reviewer. Find the bugs.',
      messages: [{ role: 'user', content: 'fn a() {}' }],
      fallbacks: 'default',
    });
    assert.equal(ran.out, 'looks fine\n');
  });

  test('prints the model output to stdout', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'x'], { respond: () => workersAiOk('the answer') });
    assert.equal(ran.out, 'the answer\n');
    assert.equal(ran.err, '');
  });

  test('--json prints output, model, lengths and elapsed time', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'abc', '--json'], {
      respond: () => workersAiOk('the answer'),
    });
    const printed = JSON.parse(ran.out) as Record<string, unknown>;
    assert.equal(printed['output'], 'the answer');
    assert.equal(printed['model'], 'workers-ai/@cf/meta/llama-3.3-70b-instruct-fp8-fast');
    assert.equal(printed['inputChars'], 3);
    assert.equal(printed['outputChars'], 10);
    assert.equal(typeof printed['elapsedMs'], 'number');
  });

  test('the global --json flag works too', async () => {
    const ran = await puls3(['--json', 'run', '--manifest', 'agent.json', '--input', 'x'], {
      environment: cloudflare,
      files: withManifest(),
    });
    assert.equal((JSON.parse(ran.out) as { output: string }).output, 'ok');
  });

  test('output over output.max_chars exits 1 and prints nothing', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'x'], {
      files: withManifest(manifest({ outputMaxChars: 3 })),
      respond: () => workersAiOk('too long'),
    });
    assert.equal(ran.code, ExitCodes.serverError);
    assert.equal(ran.out, '');
    assert.match(ran.err, /^error: OutputTooLong: /);
  });

  test('a blank output exits 1', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'x'], { respond: () => workersAiOk('  ') });
    assert.equal(ran.code, ExitCodes.serverError);
    assert.match(ran.err, /^error: EmptyOutput: /);
  });

  test('an HTTP error exits 1 without the body or the credential', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'x'], {
      respond: () =>
        new Response(
          JSON.stringify({ success: false, errors: [{ code: 10000, message: 'bad token cf-secret-token' }] }),
          {
            status: 401,
          },
        ),
    });
    assert.equal(ran.code, ExitCodes.serverError);
    assert.equal(ran.err, 'error: ProviderError: workers-ai answered HTTP 401 (cloudflare_10000)\n');
    assert.doesNotMatch(ran.err, /cf-secret-token/);
  });

  test('an anthropic refusal exits 1', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'x'], {
      files: withManifest(manifest({ provider: 'anthropic', modelId: 'claude-sonnet-5-5' })),
      environment: anthropic,
      respond: () => anthropicOk('', 'refusal'),
    });
    assert.equal(ran.code, ExitCodes.serverError);
    assert.match(ran.err, /^error: Refused: /);
  });

  test('anthropic max_tokens is OutputTruncated', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'x'], {
      files: withManifest(manifest({ provider: 'anthropic', modelId: 'claude-sonnet-5-5' })),
      environment: anthropic,
      respond: () => anthropicOk('partial', 'max_tokens'),
    });
    assert.match(ran.err, /^error: OutputTruncated: /);
  });

  test('a network failure exits 69 as Unreachable', async () => {
    const ran = await run(['--manifest', 'agent.json', '--input', 'x'], { fetchError: new TypeError('fetch failed') });
    assert.equal(ran.code, ExitCodes.unavailable);
    assert.equal(ran.err, 'error: Unreachable: workers-ai could not be reached\n');
  });
});
