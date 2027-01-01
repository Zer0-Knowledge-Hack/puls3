import assert from 'node:assert/strict';
import { describe, test } from 'node:test';

import {
  ChainSubmissionFailed,
  Puls3ApiError,
  Puls3HttpError,
  Puls3NetworkError,
  SessionRequired,
  SigningRefused,
  formatUsdc,
} from '@puls3_org/sdk';

import { ExitCodes, defaultApiUrl, printable } from '../src/cli.js';
import { FakeSdk, agent, api, draft, manifest, otherWallet, prepared, puls3, session, wallet } from './support.js';

describe('catalog list', () => {
  test('prints one line per agent on stdout', async () => {
    const sdk = new FakeSdk();
    sdk.agents = [agent('agt-001', 7), agent('agt-002', 8, 12_500_000)];
    const run = await puls3(['catalog', 'list'], { sdk, environment: api });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.equal(
      run.out,
      '2 agents\n' +
        'agt-001    #7          0.50 USDC  4.5  Agent agt-001\n' +
        'agt-002    #8          1.25 USDC  4.5  Agent agt-002\n',
    );
    assert.equal(run.err, '');
  });

  test('--json prints the agents as a JSON array with fixed fields', async () => {
    const sdk = new FakeSdk();
    sdk.agents = [agent('agt-001', 7)];
    const run = await puls3(['--json', 'catalog', 'list'], { sdk, environment: api });
    assert.deepEqual(JSON.parse(run.out), [
      {
        id: 'agt-001',
        registryId: 7,
        name: 'Agent agt-001',
        description: 'Summarizes text.',
        skills: ['summarize', 'translate'],
        priceUsdcStroops: 5_000_000,
        wallet: null,
        model: 'llama-3.1-8b',
        rating: 4.5,
        paidHireCount: 3,
      },
    ]);
  });

  test('an agent that nobody has rated shows no number', async () => {
    const sdk = new FakeSdk();
    sdk.agents = [
      { ...agent('agt-001', 7), rating: 4, paidHireCount: 0 },
      { ...agent('agt-002', 8), rating: 4.17, paidHireCount: 1 },
    ];
    const list = await puls3(['catalog', 'list'], { sdk, environment: api });
    assert.match(list.out, /USDC {2}- {4}Agent agt-001\n/);
    assert.match(list.out, /USDC {2}4\.2 {2}Agent agt-002\n/);
    const unrated = await puls3(['catalog', 'get', 'agt-001'], { sdk, environment: api });
    assert.match(unrated.out, /^rating {7}no ratings yet$/m);
    const rated = await puls3(['catalog', 'get', 'agt-002'], { sdk, environment: api });
    assert.match(rated.out, /^rating {7}4\.2 \(1 paid hire\)$/m);
  });

  test('an empty catalog says so', async () => {
    const run = await puls3(['catalog', 'list'], { environment: api });
    assert.equal(run.out, '0 agents\n');
  });

  test('an extra argument is a usage error', async () => {
    const run = await puls3(['catalog', 'list', 'x'], { environment: api });
    assert.equal(run.code, ExitCodes.usage);
    assert.match(run.err, /^error: Usage: /);
    assert.equal(run.connected.length, 0);
  });
});

describe('catalog get', () => {
  test('prints the agent', async () => {
    const sdk = new FakeSdk();
    sdk.agents = [agent('agt-001', 7)];
    const run = await puls3(['catalog', 'get', 'agt-001'], { sdk, environment: api });
    assert.equal(run.code, ExitCodes.ok);
    assert.equal(
      run.out,
      'agt-001  Agent agt-001\n' +
        'registry id  7\n' +
        'price        0.50 USDC\n' +
        'rating       4.5 (3 paid hires)\n' +
        'skills       summarize, translate\n' +
        'model        llama-3.1-8b\n' +
        'wallet       -\n' +
        '\n' +
        'Summarizes text.\n',
    );
  });

  test('an unknown id exits 3 with NotFound on stderr only', async () => {
    const run = await puls3(['catalog', 'get', 'agt-999'], { environment: api });
    assert.equal(run.code, ExitCodes.notFound);
    assert.equal(run.out, '');
    assert.equal(run.err, 'error: NotFound: no agent with id agt-999\n');
  });

  for (const rest of [[], ['a', 'b'], ['  ']]) {
    test(`${JSON.stringify(rest)} is a usage error without calling the server`, async () => {
      const run = await puls3(['catalog', 'get', ...rest], { environment: api });
      assert.equal(run.code, ExitCodes.usage);
      assert.equal(run.connected.length, 0);
    });
  }
});

describe('server errors', () => {
  test('a server error code exits 1 with its code on stderr', async () => {
    const sdk = new FakeSdk();
    sdk.error = new Puls3ApiError('RateLimited', 'slow down', null);
    const run = await puls3(['catalog', 'list'], { sdk, environment: api });
    assert.equal(run.code, ExitCodes.serverError);
    assert.equal(run.err, 'error: RateLimited: slow down\n');
    assert.equal(run.out, '');
  });

  test('a catalog outage exits 69, never an empty list', async () => {
    const sdk = new FakeSdk();
    sdk.error = new Puls3ApiError('AgentCatalogUnavailable', 'chain down', null);
    const run = await puls3(['catalog', 'list'], { sdk, environment: api });
    assert.equal(run.code, ExitCodes.unavailable);
    assert.equal(run.err, 'error: AgentCatalogUnavailable: chain down\n');
    assert.equal(run.out, '');
  });

  test('an unreachable server exits 69 and names the URL', async () => {
    const sdk = new FakeSdk();
    sdk.error = new Puls3NetworkError('connection refused');
    const run = await puls3(['catalog', 'list'], { sdk, environment: api });
    assert.equal(run.code, ExitCodes.unavailable);
    assert.equal(run.err, 'error: Unreachable: https://api.puls3.test/: connection refused\n');
  });

  test('an HTTP error other than 401 exits 69', async () => {
    const sdk = new FakeSdk();
    sdk.error = new Puls3HttpError(502, 'HTTP 502');
    const run = await puls3(['catalog', 'list'], { sdk, environment: api });
    assert.equal(run.code, ExitCodes.unavailable);
    assert.match(run.err, /^error: Unreachable: /);
  });
});

describe('API URL', () => {
  test('falls back to PULS3_API_URL', async () => {
    const run = await puls3(['catalog', 'list'], { environment: api });
    assert.deepEqual(run.connected, [{ apiUrl: 'https://api.puls3.test/', signer: false }]);
  });

  test('--api wins over PULS3_API_URL', async () => {
    const run = await puls3(['--api', 'https://other.test/', 'catalog', 'list'], { environment: api });
    assert.equal(run.connected[0]!.apiUrl, 'https://other.test/');
  });

  test('with no --api and no PULS3_API_URL it uses the public testnet server', async () => {
    const run = await puls3(['catalog', 'list']);
    assert.equal(run.code, ExitCodes.ok);
    assert.deepEqual(run.connected, [{ apiUrl: 'https://puls3-testnet.api.serverpod.space/', signer: false }]);
    assert.equal(defaultApiUrl, 'https://puls3-testnet.api.serverpod.space/');
  });

  test('an empty PULS3_API_URL also falls back to the public testnet server', async () => {
    const run = await puls3(['catalog', 'list'], { environment: { PULS3_API_URL: '  ' } });
    assert.equal(run.connected[0]!.apiUrl, defaultApiUrl);
  });

  test('a relative or non-http URL is a usage error', async () => {
    const run = await puls3(['--api', 'ftp://x', 'catalog', 'list']);
    assert.equal(run.code, ExitCodes.usage);
    assert.match(run.err, /absolute http or https URL/);
  });
});

describe('usage', () => {
  for (const args of [['--help'], ['-h'], ['catalog', '--help'], ['studio', 'deploy', '--help']]) {
    test(`${args.join(' ')} prints the usage on stdout and exits 0`, async () => {
      const run = await puls3(args);
      assert.equal(run.code, ExitCodes.ok);
      assert.match(run.out, /^Usage: puls3 /);
      assert.equal(run.err, '');
    });
  }

  for (const args of [[], ['nope'], ['catalog'], ['catalog', 'nope'], ['--nope'], ['--api']]) {
    test(`${JSON.stringify(args)} is a usage error on stderr`, async () => {
      const run = await puls3(args);
      assert.equal(run.code, ExitCodes.usage);
      assert.match(run.err, /^error: Usage: /);
      assert.match(run.err, /Usage: puls3 /);
      assert.equal(run.out, '');
    });
  }

  test('the usage lists the option block like the Dart CLI', async () => {
    const run = await puls3(['--help']);
    assert.match(run.out, /-h, --help {9}Print this usage\.\n {4}--api=<url> {4}The puls3 server URL/);
  });
});

describe('hire get', () => {
  test('prints the hire of the session wallet', async () => {
    const sdk = new FakeSdk();
    const run = await puls3(['hire', 'get', '12', '--wallet', wallet], { sdk, environment: api });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.deepEqual(sdk.calls, [`getHire 12 ${wallet}`]);
    assert.equal(
      run.out,
      'hire 12  submitted\n' +
        'agent        agt-001  Agent agt-001\n' +
        'price        0.50 USDC\n' +
        'job id       34\n' +
        'expires      -\n' +
        'approve by   2026-11-12T00:00:00.000Z\n' +
        'payment      -\n' +
        '\n' +
        'input\n' +
        'summarise this\n' +
        '\n' +
        'result\n' +
        'a summary\n',
    );
  });

  test('takes the wallet from PULS3_WALLET', async () => {
    const sdk = new FakeSdk();
    await puls3(['hire', 'get', '12'], { sdk, environment: { ...api, PULS3_WALLET: wallet } });
    assert.deepEqual(sdk.calls, [`getHire 12 ${wallet}`]);
  });

  test('--json prints fixed fields', async () => {
    const run = await puls3(['--json', 'hire', 'get', '12', '--wallet', wallet], { environment: api });
    assert.deepEqual(JSON.parse(run.out), {
      id: 12,
      status: 'submitted',
      agentId: 'agt-001',
      agentName: 'Agent agt-001',
      consumer: wallet,
      priceUsdcStroops: 5_000_000,
      jobId: 34,
      expiresAt: null,
      approvalDeadline: '2026-11-12T00:00:00.000Z',
      input: 'summarise this',
      result: 'a summary',
      rejectReason: null,
      paymentExplorerUrl: null,
    });
  });

  for (const args of [
    ['hire', 'get'],
    ['hire', 'get', '0'],
    ['hire', 'get', 'x'],
    ['hire', 'get', '12'],
  ]) {
    test(`${args.join(' ')} is a usage error without calling the server`, async () => {
      const run = await puls3(args, { environment: api });
      assert.equal(run.code, ExitCodes.usage);
      assert.equal(run.connected.length, 0);
    });
  }
});

describe('untrusted text', () => {
  const nasty = 'evil\u001b[2J‮txt\u0007';

  test('plain output drops control and bidi characters', async () => {
    const sdk = new FakeSdk();
    sdk.result = nasty;
    const run = await puls3(['hire', 'get', '12', '--wallet', wallet], { sdk, environment: api });
    assert.match(run.out, /\nevil\[2Jtxt\n/);
    // eslint-disable-next-line no-control-regex -- the output must hold no control character.
    assert.doesNotMatch(run.out, /[\u001b‮\u0007]/);
  });

  test('--json escapes control characters and drops bidi ones', async () => {
    const sdk = new FakeSdk();
    sdk.result = nasty;
    const run = await puls3(['--json', 'hire', 'get', '12', '--wallet', wallet], { sdk, environment: api });
    assert.equal(JSON.parse(run.out).result, 'evil\u001b[2Jtxt\u0007');
    assert.doesNotMatch(run.out, /‮/);
  });

  test('a server error message is cleaned too', async () => {
    const sdk = new FakeSdk();
    sdk.error = new Puls3ApiError('Boom', `bad\u001b[31m red`, null);
    const run = await puls3(['catalog', 'list'], { sdk, environment: api });
    assert.equal(run.err, 'error: Boom: bad[31m red\n');
  });

  test('printable keeps tabs, newlines and ordinary text', () => {
    assert.equal(printable('a\tb\nc ñ €'), 'a\tb\nc ñ €');
  });
});

describe('hire prepare-complete and prepare-reject', () => {
  test('prepare-complete prints the unsigned envelope and nothing else is called', async () => {
    const sdk = new FakeSdk();
    const run = await puls3(['hire', 'prepare-complete', '12'], { sdk, environment: api });
    assert.equal(run.code, ExitCodes.ok);
    assert.deepEqual(sdk.calls, ['prepareComplete 12']);
    assert.equal(
      run.out,
      'preparation  prep-1\n' +
        'purpose      complete\n' +
        `signer       ${wallet}\n` +
        'network      Test SDF Network ; September 2015\n' +
        'expires      2026-11-11T12:00:00.000Z\n' +
        '\n' +
        'unsigned transaction (not signed, not submitted):\n' +
        'AAAAunsigned\n',
    );
  });

  test('prepare-reject passes the reason', async () => {
    const sdk = new FakeSdk();
    await puls3(['hire', 'prepare-reject', '12', '--reason', 'off topic'], { sdk, environment: api });
    assert.deepEqual(sdk.calls, ['prepareReject 12 off topic']);
  });

  test('--json prints the envelope fields', async () => {
    const run = await puls3(['--json', 'hire', 'prepare-complete', '12'], { environment: api });
    assert.deepEqual(JSON.parse(run.out), {
      preparationId: 'prep-1',
      purpose: 'complete',
      signer: wallet,
      networkPassphrase: 'Test SDF Network ; September 2015',
      unsignedTransactionXdr: 'AAAAunsigned',
      expiresAt: '2026-11-11T12:00:00.000Z',
    });
  });

  test('prepare-reject without --reason is a usage error', async () => {
    const run = await puls3(['hire', 'prepare-reject', '12'], { environment: api });
    assert.equal(run.code, ExitCodes.usage);
    assert.equal(run.connected.length, 0);
  });
});

describe('studio test-run', () => {
  test('prints the model output and the runs left', async () => {
    const sdk = new FakeSdk();
    const run = await puls3(['studio', 'test-run', '--draft', '7', '--input', 'hello'], { sdk, environment: api });
    assert.equal(run.out, 'model says: hello\n\n1 test run left today\n');
    assert.deepEqual(sdk.calls, ['testRun 7 hello']);
  });

  for (const args of [
    ['--input', 'x'],
    ['--draft', '7'],
    ['--draft', '0', '--input', 'x'],
    ['extra', '--draft', '7', '--input', 'x'],
  ]) {
    test(`${args.join(' ')} is a usage error without calling the server`, async () => {
      const run = await puls3(['studio', 'test-run', ...args], { environment: api });
      assert.equal(run.code, ExitCodes.usage);
      assert.equal(run.connected.length, 0);
    });
  }
});

describe('studio hire-as', () => {
  test('prints the hire id and where the tx hashes are', async () => {
    const sdk = new FakeSdk();
    const run = await puls3(
      ['studio', 'hire-as', '--as', '28', '--agent', '29', '--input', 'summarize', '--budget', '0.1'],
      { sdk, environment: api },
    );
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.deepEqual(sdk.calls, ['hireAgentAs 28 29 summarize 1000000']);
    assert.match(run.out, /^Hire 41 of agent 29 funded\.\n/);
  });

  test('an agent cannot hire itself', async () => {
    const run = await puls3(['studio', 'hire-as', '--as', '28', '--agent', '28', '--input', 'x', '--budget', '1'], {
      environment: api,
    });
    assert.equal(run.code, ExitCodes.usage);
    assert.match(run.err, /cannot hire itself/);
  });

  for (const budget of ['0', '-1', '1.12345678', 'abc']) {
    test(`budget ${budget} is a usage error`, async () => {
      const run = await puls3(
        ['studio', 'hire-as', '--as', '28', '--agent', '29', '--input', 'x', '--budget', budget],
        {
          environment: api,
        },
      );
      assert.equal(run.code, ExitCodes.usage);
      assert.equal(run.connected.length, 0);
    });
  }
});

describe('session', () => {
  test('a session file that cannot be used exits 74', async () => {
    const run = await puls3(['catalog', 'list'], {
      environment: api,
      connectError: Object.assign(new Error('EACCES: permission denied'), {
        code: 'EACCES',
        path: '/home/x/session.json',
      }),
    });
    assert.equal(run.code, ExitCodes.sessionFile);
    assert.equal(run.err, 'error: SessionFile: EACCES: permission denied: /home/x/session.json\n');
  });

  test('a call without a session exits 77 and names the variable', async () => {
    const sdk = new FakeSdk();
    sdk.error = new SessionRequired('getHire');
    const run = await puls3(['hire', 'get', '12', '--wallet', wallet], { sdk, environment: api });
    assert.equal(run.code, ExitCodes.noSession);
    assert.match(run.err, /^error: SessionRequired: getHire needs a wallet session\. .*PULS3_REFRESH_TOKEN/);
  });

  test('a refused session exits 77', async () => {
    const sdk = new FakeSdk();
    sdk.error = new Puls3HttpError(401, 'HTTP 401');
    const run = await puls3(['studio', 'drafts'], { sdk, environment: api });
    assert.equal(run.code, ExitCodes.noSession);
    assert.match(run.err, /^error: Unauthorized: /);
  });
});

describe('studio drafts', () => {
  test('lists the drafts', async () => {
    const sdk = new FakeSdk();
    sdk.drafts = [draft(12, 3, { deployState: 'live', agentId: 'studio-12' }), draft(13, 1)];
    const run = await puls3(['studio', 'drafts'], { sdk, environment: api });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.equal(
      run.out,
      '2 drafts\n' +
        '#12     rev 3    live       studio-12    Soroban Pre-Audit\n' +
        '#13     rev 1    draft      -            Soroban Pre-Audit\n',
    );
  });

  test('--json prints fixed fields', async () => {
    const sdk = new FakeSdk();
    sdk.drafts = [draft(12, 3, { deployState: 'live', liveVersion: 2, agentId: 'studio-12' })];
    const run = await puls3(['--json', 'studio', 'drafts'], { sdk, environment: api });
    assert.deepEqual(JSON.parse(run.out), [
      {
        draftId: 12,
        name: 'Soroban Pre-Audit',
        revision: 3,
        deployState: 'live',
        liveVersion: 2,
        agentId: 'studio-12',
      },
    ]);
  });
});

describe('studio create and update', () => {
  const files = { 'agent.json': JSON.stringify(manifest()) };

  test('create saves the checked manifest as a new draft', async () => {
    const sdk = new FakeSdk();
    const run = await puls3(['studio', 'create', '--manifest', 'agent.json'], { sdk, environment: api, files });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.deepEqual(sdk.calls, ['saveDraft {}']);
    assert.deepEqual(sdk.saved[0]!.draft, {
      name: 'Soroban Pre-Audit',
      description: 'Reviews a Soroban contract before an audit.',
      skills: [
        {
          id: 'soroban-security-review',
          name: 'Soroban security review',
          description: 'Finds security issues.',
          tags: ['soroban'],
        },
        { id: 'auth-check', name: 'Authorization check', description: 'Checks require_auth.', tags: [] },
      ],
      model: { provider: 'workers-ai', id: '@cf/meta/llama-3.3-70b-instruct-fp8-fast' },
      systemPrompt: 'You are a Soroban security reviewer. Find the bugs.',
      inputType: 'text',
      inputMaxChars: 8000,
      outputType: 'markdown',
      outputMaxChars: 6000,
      price: { asset: 'USDC', amount: 5_000_000 },
      subcontract: null,
    });
    assert.match(run.out, /^Created draft 31, revision 1 \(draft\)\.\n/);
  });

  test('create --json prints the draft', async () => {
    const run = await puls3(['--json', 'studio', 'create', '--manifest', 'agent.json'], { environment: api, files });
    assert.deepEqual(JSON.parse(run.out), {
      draftId: 31,
      name: 'Soroban Pre-Audit',
      revision: 1,
      deployState: 'draft',
      liveVersion: null,
      agentId: null,
    });
  });

  test('an invalid manifest exits 65 listing every rule and sends nothing', async () => {
    const bad = { 'agent.json': JSON.stringify(manifest({ overrides: { name: 'ab', system_prompt: 'short' } })) };
    const run = await puls3(['studio', 'create', '--manifest', 'agent.json'], { environment: api, files: bad });
    assert.equal(run.code, ExitCodes.invalidData);
    assert.equal(
      run.err,
      'error: InvalidManifest: invalid agent manifest: name must be at least 3 characters; ' +
        'system prompt must be at least 20 characters\n',
    );
    assert.equal(run.connected.length, 0);
  });

  test('a missing manifest file exits 66 and sends nothing', async () => {
    const run = await puls3(['studio', 'create', '--manifest', 'nope.json'], { environment: api });
    assert.equal(run.code, ExitCodes.noInput);
    assert.match(run.err, /^error: ManifestUnreadable: nope\.json: /);
    assert.equal(run.connected.length, 0);
  });

  const withSubcontract = {
    'agent.json': JSON.stringify(
      manifest({ overrides: { subcontract: { max_children: 2, suggested_reserve: 1_000_000 } } }),
    ),
  };
  const subcontracting = (revision: number) =>
    draft(12, revision, {
      manifest: { ...draft(12).manifest, subcontract: { maxChildren: 2, suggestedReserve: 1_000_000 } },
    });

  test('create saves the subcontract in the manifest (#456)', async () => {
    const sdk = new FakeSdk();
    const run = await puls3(['studio', 'create', '--manifest', 'agent.json'], {
      sdk,
      environment: api,
      files: withSubcontract,
    });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.deepEqual(sdk.saved[0]!.draft.subcontract, { maxChildren: 2, suggestedReserve: 1_000_000 });
  });

  test('a manifest with tools is refused: the SDK draft cannot carry them', async () => {
    const tools = {
      'agent.json': JSON.stringify(manifest({ overrides: { tools: [{ integration: 'tia', operation: 'getRoute' }] } })),
    };
    const run = await puls3(['studio', 'create', '--manifest', 'agent.json'], { environment: api, files: tools });
    assert.equal(run.code, ExitCodes.invalidData);
    assert.equal(run.err, 'error: InvalidManifest: tools cannot be saved from the CLI yet (#275)\n');
    assert.equal(run.connected.length, 0);
  });

  test('update saves against the revision the builder names', async () => {
    const sdk = new FakeSdk();
    const run = await puls3(['studio', 'update', '--draft', '12', '--revision', '3', '--manifest', 'agent.json'], {
      sdk,
      environment: api,
      files,
    });
    assert.equal(run.code, ExitCodes.ok, run.err);
    // The read only checks the subcontract: the save still names revision 3,
    // never the revision the read returned.
    assert.deepEqual(sdk.calls, ['getDraft 12', 'saveDraft {"draftId":12,"revision":3}']);
    assert.match(run.out, /^Saved draft 12, revision 4/);
  });

  test('update with a subcontract in the file saves it without reading the draft', async () => {
    const sdk = new FakeSdk();
    sdk.drafts = [subcontracting(3)];
    const run = await puls3(['studio', 'update', '--draft', '12', '--revision', '3', '--manifest', 'agent.json'], {
      sdk,
      environment: api,
      files: withSubcontract,
    });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.deepEqual(sdk.calls, ['saveDraft {"draftId":12,"revision":3}']);
    assert.deepEqual(sdk.saved[0]!.draft.subcontract, { maxChildren: 2, suggestedReserve: 1_000_000 });
  });

  test('update refuses to drop a subcontract the revision has and the file leaves out (#456)', async () => {
    const sdk = new FakeSdk();
    sdk.drafts = [subcontracting(3)];
    const run = await puls3(['studio', 'update', '--draft', '12', '--revision', '3', '--manifest', 'agent.json'], {
      sdk,
      environment: api,
      files,
    });
    assert.equal(run.code, ExitCodes.invalidData);
    assert.equal(
      run.err,
      'error: SubcontractDropped: revision 3 of draft 12 subcontracts (max_children 2, suggested_reserve 1000000) ' +
        'and the file has no subcontract. Add it to the file to keep it, or set "subcontract": null to remove it. ' +
        'Nothing was saved.\n',
    );
    assert.equal(run.out, '');
    assert.deepEqual(sdk.calls, ['getDraft 12']);
  });

  test('update with "subcontract": null removes it', async () => {
    const sdk = new FakeSdk();
    sdk.drafts = [subcontracting(3)];
    const remove = { 'agent.json': JSON.stringify(manifest({ overrides: { subcontract: null } })) };
    const run = await puls3(['studio', 'update', '--draft', '12', '--revision', '3', '--manifest', 'agent.json'], {
      sdk,
      environment: api,
      files: remove,
    });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.deepEqual(sdk.calls, ['saveDraft {"draftId":12,"revision":3}']);
    assert.equal(sdk.saved[0]!.draft.subcontract, null);
  });

  test('update against an older revision leaves the conflict to the server', async () => {
    const sdk = new FakeSdk();
    sdk.drafts = [subcontracting(4)];
    const run = await puls3(['studio', 'update', '--draft', '12', '--revision', '3', '--manifest', 'agent.json'], {
      sdk,
      environment: api,
      files,
    });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.deepEqual(sdk.calls, ['getDraft 12', 'saveDraft {"draftId":12,"revision":3}']);
  });

  test('update on a revision conflict exits 1 with DraftVersionConflict', async () => {
    const sdk = new FakeSdk();
    sdk.saveDraft = async () => {
      throw new Puls3ApiError('DraftVersionConflict', 'the draft changed', null);
    };
    const run = await puls3(['studio', 'update', '--draft', '12', '--revision', '3', '--manifest', 'agent.json'], {
      sdk,
      environment: api,
      files,
    });
    assert.equal(run.code, ExitCodes.serverError);
    assert.equal(run.err, 'error: DraftVersionConflict: the draft changed\n');
  });

  for (const args of [
    ['--draft', '12', '--revision', '3'],
    ['--revision', '3', '--manifest', 'agent.json'],
    ['--draft', '12', '--manifest', 'agent.json'],
    ['--draft', 'x', '--revision', '3', '--manifest', 'agent.json'],
    ['--draft', '12', '--revision', '0', '--manifest', 'agent.json'],
  ]) {
    test(`update ${args.join(' ')} is a usage error`, async () => {
      const run = await puls3(['studio', 'update', ...args], { environment: api, files });
      assert.equal(run.code, ExitCodes.usage);
      assert.equal(run.connected.length, 0);
    });
  }
});

describe('studio deploy', () => {
  const key = { ...api, PULS3_SECRET_KEY: 'SGOODKEY' };

  test('without PULS3_SECRET_KEY it exits 78 before connecting', async () => {
    const run = await puls3(['studio', 'deploy', '--draft', '12'], { environment: api });
    assert.equal(run.code, ExitCodes.missingCredential);
    assert.match(run.err, /^error: MissingSecretKey: .*PULS3_SECRET_KEY.*Nothing was sent\./);
    assert.equal(run.connected.length, 0);
  });

  test('an invalid key exits 78 without echoing it', async () => {
    const run = await puls3(['studio', 'deploy', '--draft', '12'], {
      environment: { ...api, PULS3_SECRET_KEY: 'not-a-key' },
      signerOf: () => {
        throw new TypeError('The secret key is not a valid S… key');
      },
    });
    assert.equal(run.code, ExitCodes.missingCredential);
    assert.match(run.err, /^error: InvalidSecretKey: /);
    assert.doesNotMatch(run.err, /not-a-key/);
    assert.equal(run.connected.length, 0);
  });

  test('a key that is not PULS3_WALLET exits 77 before connecting', async () => {
    const run = await puls3(['studio', 'deploy', '--draft', '12'], {
      environment: { ...api, PULS3_SECRET_KEY: 'SBADKEY', PULS3_WALLET: wallet },
    });
    assert.equal(run.code, ExitCodes.noSession);
    // It names both wallets and says what to change (#468).
    assert.equal(
      run.err,
      `error: WalletMismatch: the key is for ${otherWallet}, but PULS3_WALLET is ${wallet}. ` +
        `Use the key of ${wallet}, or set PULS3_WALLET to ${otherWallet}. Nothing was sent.
`,
    );
    assert.equal(run.connected.length, 0);
  });

  test('connects with the signer and prints each state, the agent and the hashes', async () => {
    const sdk = new FakeSdk();
    sdk.deployStates = [
      session('awaitingRegistrationSignature', { preparation: prepared('registerFull', 'aa'.repeat(32)) }),
      session('registrationSubmitted'),
      session('awaitingWalletAuthorization'),
      session('publishing'),
      session('active'),
    ];
    const run = await puls3(['studio', 'deploy', '--draft', '12'], {
      sdk,
      environment: { ...key, PULS3_WALLET: wallet },
    });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.deepEqual(run.connected, [{ apiUrl: 'https://api.puls3.test/', signer: true }]);
    assert.deepEqual(sdk.calls, ['deploy 12']);
    assert.equal(
      run.out,
      'state        awaitingRegistrationSignature\n' +
        'state        registrationSubmitted\n' +
        'state        awaitingWalletAuthorization\n' +
        'state        publishing\n' +
        'state        active\n' +
        '\n' +
        'Draft 12 is active.\n' +
        'agent id     44\n' +
        `agent wallet ${otherWallet}\n` +
        'transactions signed with your key:\n' +
        `  ${'aa'.repeat(32)}\n`,
    );
  });

  test('--json keeps stdout one document and moves progress to stderr', async () => {
    const sdk = new FakeSdk();
    sdk.deployStates = [session('publishing'), session('active')];
    const run = await puls3(['--json', 'studio', 'deploy', '--draft', '12'], { sdk, environment: key });
    assert.deepEqual(JSON.parse(run.out), {
      draftId: 12,
      state: 'active',
      agentId: 44,
      agentWallet: otherWallet,
      transactions: [],
    });
    assert.equal(run.err, 'state        publishing\nstate        active\n');
  });

  test('a refused signature exits 1 with SigningRefused', async () => {
    const sdk = new FakeSdk();
    sdk.error = new SigningRefused('call', 'the envelope calls another contract');
    const run = await puls3(['studio', 'deploy', '--draft', '12'], { sdk, environment: key });
    assert.equal(run.code, ExitCodes.serverError);
    assert.match(run.err, /^error: SigningRefused: Refused to sign \(call\)/);
  });

  test('a failed deploy exits 1 with ChainSubmissionFailed', async () => {
    const sdk = new FakeSdk();
    sdk.error = new ChainSubmissionFailed('deploy', 'PublicationFailed');
    const run = await puls3(['studio', 'deploy', '--draft', '12'], { sdk, environment: key });
    assert.equal(run.code, ExitCodes.serverError);
    assert.match(run.err, /^error: ChainSubmissionFailed: .*PublicationFailed/);
  });

  test('a hash is listed only once the deploy moved past its signature', async () => {
    const sdk = new FakeSdk();
    const expired = 'ee'.repeat(32);
    const signed = 'aa'.repeat(32);
    // The SDK reports the first preparation, finds it expired and asks for a
    // new one without signing it; only the second one is signed.
    sdk.deployStates = [
      session('awaitingRegistrationSignature', { preparation: prepared('registerFull', expired) }),
      session('awaitingRegistrationSignature', { preparation: prepared('registerFull', signed) }),
      session('registrationSubmitted'),
      session('active'),
    ];
    const run = await puls3(['--json', 'studio', 'deploy', '--draft', '12'], { sdk, environment: key });
    assert.deepEqual(JSON.parse(run.out).transactions, [signed]);
  });

  test('a deploy that stops at the signature lists no hash', async () => {
    const sdk = new FakeSdk();
    sdk.deployStates = [
      session('awaitingRegistrationSignature', { preparation: prepared('registerFull', 'aa'.repeat(32)) }),
    ];
    const run = await puls3(['--json', 'studio', 'deploy', '--draft', '12'], { sdk, environment: key });
    assert.deepEqual(JSON.parse(run.out).transactions, []);
  });

  test('no other command connects with a signer, even with a key set', async () => {
    const run = await puls3(['studio', 'drafts'], { environment: key });
    assert.deepEqual(run.connected, [{ apiUrl: 'https://api.puls3.test/', signer: false }]);
  });

  for (const args of [[], ['--draft', '0'], ['--draft', 'x'], ['extra', '--draft', '12']]) {
    test(`deploy ${JSON.stringify(args)} is a usage error`, async () => {
      const run = await puls3(['studio', 'deploy', ...args], { environment: key });
      assert.equal(run.code, ExitCodes.usage);
      assert.equal(run.connected.length, 0);
    });
  }
});

describe('formatUsdc, from the SDK, as the CLI prints prices', () => {
  test('keeps two decimals and drops trailing zeros past them', () => {
    assert.equal(formatUsdc(5_000_000), '0.50');
    assert.equal(formatUsdc(12_500_000), '1.25');
    assert.equal(formatUsdc(1), '0.0000001');
    assert.equal(formatUsdc(10_000_000), '1.00');
  });
});

describe('an error the CLI does not know', () => {
  test('from a call: one Internal line and exit 70, no stack trace', async () => {
    const sdk = new FakeSdk();
    sdk.error = new RangeError('boom');
    const run = await puls3(['catalog', 'list'], { sdk, environment: api });
    assert.equal(run.code, ExitCodes.internal);
    assert.equal(run.err, 'error: Internal: boom\n');
    assert.equal(run.out, '');
  });

  test('from connecting: the same', async () => {
    const run = await puls3(['hire', 'get', '12', '--wallet', wallet], {
      environment: api,
      connectError: new RangeError('boom'),
    });
    assert.equal(run.code, ExitCodes.internal);
    assert.equal(run.err, 'error: Internal: boom\n');
  });
});
