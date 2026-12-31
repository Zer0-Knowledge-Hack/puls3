/**
 * The port of `puls3_mcp/test/puls3_mcp_server_test.dart`: an MCP client
 * connected in memory to the server, over a fake SDK.
 */
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { afterEach, describe, test } from 'node:test';

import { Client } from '@modelcontextprotocol/sdk/client/index.js';
import { InMemoryTransport } from '@modelcontextprotocol/sdk/inMemory.js';
import {
  InvalidArgument,
  Puls3ApiError,
  Puls3HttpError,
  Puls3NetworkError,
  type AgentSummary,
  type CreateHireResult,
  type HireDetail,
  type PreparedTransaction,
  type TestRunResult,
} from '@puls3_org/sdk';

import {
  createPuls3McpServer,
  emptyCatalogSdk,
  parseNetwork,
  redactedTokens,
  sessionMissing,
  sessionRefused,
  toolNames,
  type McpSdk,
  type NetworkName,
} from '../src/server.js';

const wallet = 'GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY';
const productionApi = 'https://puls3-testnet.api.serverpod.space/';

function agent(id: string, registryId: number, price = 5_000_000): AgentSummary {
  return {
    id,
    registryId,
    name: `Agent ${id}`,
    description: 'Summarizes text.',
    skills: ['summarize'],
    priceUsdcStroops: price,
    wallet: null,
    model: 'llama-3.1-8b',
    rating: 4.5,
    paidHireCount: 3,
    hireable: true,
  };
}

function prepared(purpose: string): PreparedTransaction {
  return {
    preparationId: 'prep-1',
    purpose,
    signer: wallet,
    networkPassphrase: 'Test SDF Network ; September 2015',
    unsignedTransactionXdr: 'AAAAAgAAAAA=',
    authorizationEntryXdr: null,
    transaction: null,
    signatureExpirationLedger: null,
    expiresAt: new Date(Date.UTC(2026, 10, 17, 4)),
  };
}

/** A fake SDK: every call is recorded, and [error] is thrown by all of them. */
class FakeSdk implements McpSdk {
  readonly calls: string[] = [];
  /** Whether createHire answers without a prepared create_job. */
  noPreparation = false;
  constructor(
    readonly hasSession: boolean,
    readonly agents: AgentSummary[] = [],
    readonly error: unknown = null,
  ) {}

  #call(name: string): void {
    this.calls.push(name);
    if (this.error !== null) throw this.error;
  }

  /** The SDK refuses an id below 1 before calling the server. */
  #id(name: string, value: number): void {
    if (value < 1) throw new InvalidArgument(name, 'must be 1 or more');
  }

  async listAgents(): Promise<AgentSummary[]> {
    this.#call('list');
    return this.agents;
  }

  async getAgent(id: string): Promise<AgentSummary | null> {
    this.#call(`get ${id}`);
    return this.agents.find((a) => a.id === id) ?? null;
  }

  async createHire(agentId: number, consumer: string, input: string, requestId: string): Promise<CreateHireResult> {
    this.#id('agentId', agentId);
    // JSON, so the test sees the exact strings, spaces included.
    this.#call(`createHire ${JSON.stringify([agentId, consumer, input, requestId])}`);
    return {
      hire: {
        id: 41,
        agentId,
        consumer,
        price: 5_000_000,
        manifestVersion: 1,
        status: null,
        paymentTransaction: null,
        runtimeStatus: null,
        failureReason: null,
        rejectedFrom: null,
        feedbackReference: null,
        subcontractReserve: 0,
        allowRelatedParty: false,
        parentHireId: null,
      },
      preparedCreateJob: this.noPreparation ? null : prepared('createJob'),
    };
  }

  async getHire(hireId: number, consumer: string): Promise<HireDetail> {
    this.#id('hireId', hireId);
    this.#call(`get ${hireId} ${consumer}`);
    return {
      hire: {
        id: hireId,
        agentId: 7,
        consumer,
        price: 5_000_000,
        manifestVersion: 1,
        status: 'submitted',
        paymentTransaction: null,
        runtimeStatus: null,
        failureReason: null,
        rejectedFrom: null,
        feedbackReference: null,
        subcontractReserve: 0,
        allowRelatedParty: false,
        parentHireId: null,
      },
      agent: agent('agt-001', 7),
      input: 'Summarize this.',
      result: 'A summary.',
      payment: null,
      jobId: 12,
      expiresAt: new Date(Date.UTC(2026, 10, 20)),
      approvalDeadline: new Date(Date.UTC(2026, 10, 19)),
      runFinished: true,
      submitErrorCode: null,
      rejectReason: null,
      escrowSubmission: null,
      feedbackSubmission: null,
      feedbackScore: null,
      paymentExplorerUrl: null,
    };
  }

  async prepareComplete(hireId: number): Promise<PreparedTransaction> {
    this.#id('hireId', hireId);
    this.#call(`prepareComplete ${hireId}`);
    return prepared('complete');
  }

  async prepareReject(hireId: number, reason: string): Promise<PreparedTransaction> {
    this.#id('hireId', hireId);
    this.#call(`prepareReject ${hireId} ${reason}`);
    return prepared('reject');
  }

  async testRun(draftId: number, input: string): Promise<TestRunResult> {
    this.#id('draftId', draftId);
    this.#call(`testRun ${draftId} ${input}`);
    return { output: `ran: ${input}`, remainingDailyRuns: 19 };
  }
}

interface Session {
  client: Client;
  sdk: FakeSdk;
  logged: string[];
  call(name: string, args?: Record<string, unknown>): Promise<{ isError: boolean; text: string }>;
}

let open: Session | null = null;
afterEach(async () => {
  await open?.client.close();
  open = null;
});

async function start(
  sdk: FakeSdk,
  options: { apiUrl?: string; appUrl?: string | null; wallet?: string | null; network?: NetworkName } = {},
): Promise<Session> {
  const logged: string[] = [];
  const server = createPuls3McpServer({
    sdk,
    apiUrl: options.apiUrl ?? 'https://api.puls3.test/',
    appUrl: options.appUrl ?? null,
    ...(options.network === undefined ? {} : { network: options.network }),
    wallet: options.wallet ?? null,
    log: (line) => logged.push(line),
  });
  const [clientSide, serverSide] = InMemoryTransport.createLinkedPair();
  const client = new Client({ name: 'test client', version: '0.0.1' });
  await Promise.all([server.connect(serverSide), client.connect(clientSide)]);
  assert.ok(client.getServerCapabilities()?.tools !== undefined);
  open = {
    client,
    sdk,
    logged,
    call: async (name, args = {}) => {
      const result = await client.callTool({ name, arguments: args });
      const content = result.content as { type: string; text: string }[];
      return { isError: result.isError === true, text: content.map((c) => c.text).join('\n') };
    },
  };
  return open;
}

const signedOut = (agents: AgentSummary[] = [], error: unknown = null) => new FakeSdk(false, agents, error);
const signedIn = (error: unknown = null) => new FakeSdk(true, [], error);

test('lists the seven tools and no others, with the Dart schemas', async () => {
  const s = await start(signedOut());
  const { tools } = await s.client.listTools();
  assert.deepEqual(
    tools.map((t) => t.name),
    [...toolNames],
  );
  assert.deepEqual(toolNames, [
    'catalog_list',
    'catalog_get',
    'hire_start',
    'hire_get',
    'hire_prepare_complete',
    'hire_prepare_reject',
    'studio_test_run',
  ]);
  const schema = (name: string) => tools.find((t) => t.name === name)!.inputSchema;
  assert.deepEqual(schema('hire_prepare_reject').required, ['hireId', 'reason']);
  assert.deepEqual(schema('studio_test_run').required, ['draftId', 'input']);
  assert.deepEqual(schema('hire_start').required, ['agentId', 'input', 'requestId']);
  assert.equal(tools.find((t) => t.name === 'hire_start')!.annotations?.destructiveHint, false);
  // The same requestId returns the same hire, so a retry is safe.
  assert.equal(tools.find((t) => t.name === 'hire_start')!.annotations?.idempotentHint, true);
  assert.equal((schema('hire_get').properties as Record<string, { type: string }>)['hireId']!.type, 'integer');
  assert.equal(tools.find((t) => t.name === 'catalog_list')!.annotations?.readOnlyHint, true);
  assert.equal(tools.find((t) => t.name === 'hire_prepare_complete')!.annotations?.destructiveHint, false);
});

describe('catalog_list', () => {
  test('returns the agents of the SDK as JSON', async () => {
    const s = await start(signedOut([agent('agt-001', 7), agent('agt-002', 8)]));
    const result = await s.call('catalog_list');
    assert.equal(result.isError, false);
    const agents = JSON.parse(result.text) as unknown[];
    assert.equal(agents.length, 2);
    assert.deepEqual(agents[0], {
      id: 'agt-001',
      registryId: 7,
      name: 'Agent agt-001',
      description: 'Summarizes text.',
      skills: ['summarize'],
      priceUsdcStroops: 5_000_000,
      priceUsdc: '0.50',
      wallet: null,
      model: 'llama-3.1-8b',
      rating: 4.5,
      paidHireCount: 3,
    });
    assert.deepEqual(s.sdk.calls, ['list']);
  });

  test('the rating is null until somebody rates the agent', async () => {
    const unrated = { ...agent('agt-001', 7), rating: 4, paidHireCount: 0 };
    const rated = { ...agent('agt-002', 8), rating: 4.17, paidHireCount: 1 };
    const s = await start(signedOut([unrated, rated]));
    const agents = JSON.parse((await s.call('catalog_list')).text) as { rating: number | null }[];
    assert.deepEqual(
      agents.map((a) => a.rating),
      [null, 4.17],
    );
  });

  test('a catalog outage is an error, never an empty list', async () => {
    const s = await start(signedOut([], new Puls3ApiError('AgentCatalogUnavailable', 'registry unreachable', null)));
    const result = await s.call('catalog_list');
    assert.equal(result.isError, true);
    assert.equal(result.text, 'error: AgentCatalogUnavailable: registry unreachable');
  });

  test('an unreachable server names the URL, without a stack trace', async () => {
    const s = await start(signedOut([], new Puls3NetworkError('connection refused')));
    const result = await s.call('catalog_list');
    assert.equal(result.isError, true);
    assert.equal(result.text, 'error: Unreachable: https://api.puls3.test/: connection refused');
  });

  test('any other failure is Internal, without a stack trace; the detail goes to the log', async () => {
    const s = await start(signedOut([], new RangeError('client is closed')));
    const result = await s.call('catalog_list');
    assert.equal(result.isError, true);
    assert.equal(result.text, 'error: Internal: unexpected RangeError; see the server log');
    assert.match(s.logged.join('\n'), /unexpected RangeError: client is closed/);
  });

  test('the URL in an error never carries user info', async () => {
    const s = await start(signedOut([], new Puls3NetworkError('connection refused')), {
      apiUrl: 'https://user:s3cret@api.puls3.test/',
    });
    const result = await s.call('catalog_list');
    assert.equal(result.text, 'error: Unreachable: https://api.puls3.test/: connection refused');
  });

  test('a server error keeps its code', async () => {
    const s = await start(signedOut([], new Puls3ApiError('RateLimited', 'slow down', null)));
    assert.equal((await s.call('catalog_list')).text, 'error: RateLimited: slow down');
  });

  test('a server error without a message prints none, as the Dart server', async () => {
    const s = await start(signedOut([], new Puls3ApiError('RateLimited', null, null)));
    assert.equal((await s.call('catalog_list')).text, 'error: RateLimited: ');
  });
});

describe('network', () => {
  test('defaults to testnet and accepts both names', () => {
    assert.equal(parseNetwork(undefined), 'testnet');
    assert.equal(parseNetwork('  '), 'testnet');
    assert.equal(parseNetwork('testnet'), 'testnet');
    assert.equal(parseNetwork(' mainnet '), 'mainnet');
  });

  test('accepts public, the name @puls3_org/sdk uses, as mainnet', () => {
    assert.equal(parseNetwork('public'), 'mainnet');
    assert.equal(parseNetwork(' public '), 'mainnet');
  });

  test('the empty mainnet catalog answers without an error', async () => {
    const session = await start(emptyCatalogSdk() as FakeSdk, { network: 'mainnet' });
    assert.deepEqual(await session.call('catalog_list'), { isError: false, text: '[]' });
    assert.deepEqual(await session.call('catalog_get', { id: 'agt-001' }), {
      isError: true,
      text: 'error: NotFound: no agent with id agt-001',
    });
  });

  test('the hire and Studio tools are refused on mainnet and call nothing', async () => {
    const sdk = new FakeSdk(true);
    const session = await start(sdk, { network: 'mainnet', wallet });
    for (const name of toolNames.filter((n) => !n.startsWith('catalog_'))) {
      const result = await session.call(name, {
        hireId: 1,
        agentId: 7,
        draftId: 1,
        input: 'x',
        requestId: 'r',
        reason: 'y',
      });
      assert.deepEqual(result, {
        isError: true,
        text: `error: NetworkUnavailable: ${name} works on testnet only; on mainnet only the catalog tools do.`,
      });
    }
    assert.deepEqual(sdk.calls, []);
  });

  const binary = (network: string, input = '') =>
    spawnSync(process.execPath, [join('build-test', 'src', 'bin', 'puls3-mcp.js')], {
      env: { PULS3_API_URL: 'http://localhost:9/', PULS3_NETWORK: network },
      encoding: 'utf8',
      input,
      timeout: 20_000,
    });

  test('the binary refuses an unknown network and lists the valid ones', () => {
    const run = binary('futurenet');
    assert.equal(run.status, 64, run.stderr);
    assert.equal(
      run.stderr,
      'error: Usage: PULS3_NETWORK must be one of testnet, mainnet (or public for mainnet): futurenet\n',
    );
  });

  test('the binary on mainnet lists an empty catalog over stdio', () => {
    const messages = [
      {
        jsonrpc: '2.0',
        id: 1,
        method: 'initialize',
        params: { protocolVersion: '2025-03-26', capabilities: {}, clientInfo: { name: 'test', version: '1' } },
      },
      { jsonrpc: '2.0', method: 'notifications/initialized' },
      { jsonrpc: '2.0', id: 2, method: 'tools/call', params: { name: 'catalog_list', arguments: {} } },
    ];
    const run = binary('mainnet', messages.map((m) => `${JSON.stringify(m)}\n`).join(''));
    const answer = run.stdout
      .split('\n')
      .filter((line) => line !== '')
      .map((line) => JSON.parse(line) as { id: number; result: { content: { text: string }[]; isError?: boolean } })
      .find((message) => message.id === 2);
    assert.equal(answer?.result.content[0]?.text, '[]', run.stderr);
    assert.ok(!answer?.result.isError);
  });
});

describe('catalog_get', () => {
  test('returns one agent', async () => {
    const s = await start(signedOut([agent('agt-007', 13)]));
    const result = await s.call('catalog_get', { id: ' agt-007 ' });
    assert.equal(result.isError, false);
    assert.equal((JSON.parse(result.text) as { registryId: number }).registryId, 13);
    assert.deepEqual(s.sdk.calls, ['get agt-007']);
  });

  test('an unknown id is NotFound', async () => {
    const s = await start(signedOut());
    const result = await s.call('catalog_get', { id: 'agt-999' });
    assert.equal(result.isError, true);
    assert.equal(result.text, 'error: NotFound: no agent with id agt-999');
  });

  test('a missing or blank id is refused without calling the server', async () => {
    const s = await start(signedOut());
    for (const args of [{}, { id: '  ' }]) {
      const result = await s.call('catalog_get', args);
      assert.equal(result.isError, true, JSON.stringify(args));
    }
    assert.deepEqual(s.sdk.calls, []);
  });
});

const sessionCalls: [string, Record<string, unknown>][] = [
  ['hire_start', { agentId: 7, input: 'Summarize this.', requestId: 'req-1', wallet }],
  ['hire_get', { hireId: 3, wallet }],
  ['hire_prepare_complete', { hireId: 3 }],
  ['hire_prepare_reject', { hireId: 3, reason: 'wrong output' }],
  ['studio_test_run', { draftId: 1, input: 'hello' }],
];

describe('without a session', () => {
  for (const [name, args] of sessionCalls) {
    test(`${name} answers SessionUnavailable and calls nothing`, async () => {
      const s = await start(signedOut());
      const result = await s.call(name, args);
      assert.equal(result.isError, true);
      assert.equal(result.text, `error: SessionUnavailable: ${sessionMissing}`);
      assert.deepEqual(s.sdk.calls, []);
    });
  }

  test('hire_get with no wallet still says the session is missing', async () => {
    const s = await start(signedOut());
    assert.match((await s.call('hire_get', { hireId: 3 })).text, /^error: SessionUnavailable:/);
  });

  test('the catalog still works', async () => {
    const s = await start(signedOut([agent('agt-001', 7)]));
    assert.equal((await s.call('catalog_list')).isError, false);
  });

  test('the message says where to get a session, with no issue link', () => {
    assert.ok(sessionMissing.includes('Copy session for CLI'));
    assert.ok(sessionMissing.includes('PULS3_REFRESH_TOKEN'));
    assert.ok(!sessionMissing.includes('issues/'));
  });
});

describe('with a session', () => {
  const ok = (result: { isError: boolean; text: string }) => {
    assert.equal(result.isError, false, result.text);
    return JSON.parse(result.text) as Record<string, unknown>;
  };

  test('hire_start returns the hire, its app URL, and its unsigned create_job, and sends nothing', async () => {
    const s = await start(signedIn(), { apiUrl: productionApi });
    const started = ok(
      await s.call('hire_start', { agentId: 7, input: 'Summarize this.', requestId: 'req-1', wallet }),
    );
    // One createHire call, and nothing after it.
    assert.deepEqual(s.sdk.calls, [`createHire ${JSON.stringify([7, wallet, 'Summarize this.', 'req-1'])}`]);
    assert.equal(started['hireUrl'], 'https://puls3.org/#/hires/41');
    assert.deepEqual(started['hire'], {
      id: 41,
      status: null,
      agentId: 7,
      consumer: wallet,
      priceUsdcStroops: 5_000_000,
      priceUsdc: '0.50',
    });
    const job = started['preparedCreateJob'] as Record<string, unknown>;
    assert.equal(job['purpose'], 'createJob');
    assert.equal(job['unsignedTransactionXdr'], 'AAAAAgAAAAA=');
    assert.equal(job['submitted'], false);
    assert.equal(
      job['next'],
      'Not signed and not sent. Open https://puls3.org/#/hires/41 in the app to sign and fund with your wallet. Headless signing of hire 41 via @puls3_org/cli is not yet available (the CLI currently offers hire get, hire prepare-complete and hire prepare-reject; @puls3_org/sdk exposes prepareCreateJob, prepareFund and submitEscrowCall).',
    );
  });

  const startOne = async (options: { apiUrl?: string; appUrl?: string | null }) => {
    const s = await start(signedIn(), { ...options, wallet });
    return ok(await s.call('hire_start', { agentId: 7, input: 'x', requestId: 'r' }));
  };

  for (const [name, options, hireUrl] of [
    ['the production API, no trailing slash', { apiUrl: productionApi.slice(0, -1) }, 'https://puls3.org/#/hires/41'],
    ['a configured app URL', { appUrl: 'http://localhost:5000/' }, 'http://localhost:5000/#/hires/41'],
    [
      'a configured app URL over the production default',
      { apiUrl: productionApi, appUrl: ' https://staging.puls3.test ' },
      'https://staging.puls3.test/#/hires/41',
    ],
    [
      'a configured app URL with user info',
      { appUrl: 'https://u:s3cret@app.puls3.test' },
      'https://app.puls3.test/#/hires/41',
    ],
  ] as const) {
    test(`hire_start links the app for ${name}`, async () => {
      assert.equal((await startOne(options))['hireUrl'], hireUrl);
    });
  }

  test('hire_start omits hireUrl for another API with no app URL configured', async () => {
    const started = await startOne({ apiUrl: 'http://localhost:8080/', appUrl: '  ' });
    assert.ok(!('hireUrl' in started));
    const job = started['preparedCreateJob'] as Record<string, unknown>;
    assert.equal(
      job['next'],
      'Not signed and not sent. Sign and fund hire 41 with your wallet in the puls3 app of this server (My hires -> Needs your action); set PULS3_APP_URL to get a link. Headless signing of hire 41 via @puls3_org/cli is not yet available (the CLI currently offers hire get, hire prepare-complete and hire prepare-reject; @puls3_org/sdk exposes prepareCreateJob, prepareFund and submitEscrowCall).',
    );
  });

  test('hire_start passes the requestId and the input exactly as given', async () => {
    // The requestId is the idempotency key: trimming it would make two keys
    // one, or one key two (#369). The tests fail if the tool changes it.
    const s = await start(signedIn());
    ok(await s.call('hire_start', { agentId: 7, input: '  text  ', requestId: '  req-1  ', wallet }));
    assert.deepEqual(s.sdk.calls, [`createHire ${JSON.stringify([7, wallet, '  text  ', '  req-1  '])}`]);
  });

  test('hire_start falls back to the wallet of the server, and trims a named one', async () => {
    const s = await start(signedIn(), { wallet });
    ok(await s.call('hire_start', { agentId: 7, input: 'x', requestId: 'r' }));
    ok(await s.call('hire_start', { agentId: 7, input: 'x', requestId: 'r', wallet: ` ${wallet} ` }));
    assert.deepEqual(s.sdk.calls, [
      `createHire ${JSON.stringify([7, wallet, 'x', 'r'])}`,
      `createHire ${JSON.stringify([7, wallet, 'x', 'r'])}`,
    ]);
  });

  test('hire_start with no wallet anywhere is refused', async () => {
    const s = await start(signedIn());
    const result = await s.call('hire_start', { agentId: 7, input: 'x', requestId: 'r' });
    assert.equal(result.isError, true);
    assert.match(result.text, /^error: Usage: .*PULS3_WALLET/);
    assert.deepEqual(s.sdk.calls, []);
  });

  test('hire_start needs a whole agentId, an input and a requestId', async () => {
    const s = await start(signedIn(), { wallet });
    for (const args of [
      { input: 'x', requestId: 'r' },
      { agentId: 7, requestId: 'r' },
      { agentId: 7, input: 'x' },
      { agentId: 7, input: '  ', requestId: 'r' },
      { agentId: 7, input: 'x', requestId: '  ' },
      { agentId: '7', input: 'x', requestId: 'r' },
      { agentId: 7.5, input: 'x', requestId: 'r' },
    ]) {
      const result = await s.call('hire_start', args);
      assert.equal(result.isError, true, JSON.stringify(args));
      assert.equal(result.text, 'error: Usage: hire_start needs an agentId, an input and a requestId.');
    }
    assert.deepEqual(s.sdk.calls, []);
  });

  test('hire_start of an agent id below 1 is refused before the server', async () => {
    const s = await start(signedIn(), { wallet });
    const result = await s.call('hire_start', { agentId: 0, input: 'x', requestId: 'r' });
    assert.match(result.text, /^error: Usage: agentId/);
    assert.deepEqual(s.sdk.calls, []);
  });

  test('hire_start without a prepared create_job returns null for it', async () => {
    const sdk = signedIn();
    sdk.noPreparation = true;
    const s = await start(sdk, { wallet });
    const started = ok(await s.call('hire_start', { agentId: 7, input: 'x', requestId: 'r' }));
    assert.equal(started['preparedCreateJob'], null);
  });

  test('hire_start keeps the code of a server error', async () => {
    const s = await start(signedIn(new Puls3ApiError('AgentNotFound', null, null)), { wallet });
    // The server sends no message for it, so the tool names the id (#461).
    assert.equal(
      (await s.call('hire_start', { agentId: 9, input: 'x', requestId: 'r' })).text,
      'error: AgentNotFound: no visible agent with registry id 9',
    );
  });

  test('hire_start keeps a message the server sends, and every other code as it is', async () => {
    const named = await start(signedIn(new Puls3ApiError('AgentNotFound', 'agent 9 was retired', null)), { wallet });
    assert.equal(
      (await named.call('hire_start', { agentId: 9, input: 'x', requestId: 'r' })).text,
      'error: AgentNotFound: agent 9 was retired',
    );
    await named.client.close();
    const other = await start(signedIn(new Puls3ApiError('AgentCannotDeliver', null, null)), { wallet });
    assert.equal(
      (await other.call('hire_start', { agentId: 9, input: 'x', requestId: 'r' })).text,
      'error: AgentCannotDeliver: ',
    );
  });

  test('hire_get returns the hire of the wallet in the call', async () => {
    const s = await start(signedIn());
    const hire = ok(await s.call('hire_get', { hireId: 3, wallet: ` ${wallet} ` }));
    assert.deepEqual(s.sdk.calls, [`get 3 ${wallet}`]);
    assert.deepEqual(hire, {
      id: 3,
      status: 'submitted',
      agentId: 'agt-001',
      agentName: 'Agent agt-001',
      consumer: wallet,
      priceUsdcStroops: 5_000_000,
      priceUsdc: '0.50',
      jobId: 12,
      expiresAt: '2026-11-20T00:00:00.000Z',
      approvalDeadline: '2026-11-19T00:00:00.000Z',
      input: 'Summarize this.',
      result: 'A summary.',
      rejectReason: null,
      paymentExplorerUrl: null,
    });
  });

  test('hire_get falls back to the wallet of the server', async () => {
    const s = await start(signedIn(), { wallet });
    ok(await s.call('hire_get', { hireId: 3 }));
    assert.deepEqual(s.sdk.calls, [`get 3 ${wallet}`]);
  });

  test('hire_get with no wallet anywhere is refused', async () => {
    const s = await start(signedIn());
    const result = await s.call('hire_get', { hireId: 3 });
    assert.equal(result.isError, true);
    assert.match(result.text, /error: Usage:/);
    assert.match(result.text, /PULS3_WALLET/);
    assert.deepEqual(s.sdk.calls, []);
  });

  for (const [tool, args, call, purpose] of [
    ['hire_prepare_complete', { hireId: 3 }, 'prepareComplete 3', 'complete'],
    ['hire_prepare_reject', { hireId: 3, reason: ' wrong output ' }, 'prepareReject 3 wrong output', 'reject'],
  ] as const) {
    test(`${tool} returns the unsigned envelope and sends nothing`, async () => {
      const s = await start(signedIn());
      const result = ok(await s.call(tool, { ...args }));
      // One prepare call, and nothing after it.
      assert.deepEqual(s.sdk.calls, [call]);
      assert.equal(result['purpose'], purpose);
      assert.equal(result['preparationId'], 'prep-1');
      assert.equal(result['signer'], wallet);
      assert.equal(result['unsignedTransactionXdr'], 'AAAAAgAAAAA=');
      assert.equal(result['expiresAt'], '2026-11-17T04:00:00.000Z');
      assert.equal(result['submitted'], false);
      assert.match(String(result['next']), /Not signed and not sent/);
    });
  }

  test('hire_prepare_reject needs a reason', async () => {
    const s = await start(signedIn());
    const result = await s.call('hire_prepare_reject', { hireId: 3, reason: '  ' });
    assert.equal(result.isError, true);
    assert.match(result.text, /error: Usage:/);
    assert.deepEqual(s.sdk.calls, []);
  });

  test('a hire id below 1 is refused before the server', async () => {
    const s = await start(signedIn(), { wallet });
    for (const tool of ['hire_get', 'hire_prepare_complete']) {
      const result = await s.call(tool, { hireId: 0 });
      assert.equal(result.isError, true, tool);
      assert.match(result.text, /error: Usage:/, tool);
    }
    assert.deepEqual(s.sdk.calls, []);
  });

  test('a hire id that is not a whole number is Usage', async () => {
    const s = await start(signedIn(), { wallet });
    for (const hireId of [1.5, '3', null]) {
      const result = await s.call('hire_prepare_complete', { hireId });
      assert.equal(result.isError, true, String(hireId));
      assert.match(result.text, /^error: Usage:/);
    }
    assert.deepEqual(s.sdk.calls, []);
  });

  test('studio_test_run returns the output and the runs left', async () => {
    const s = await start(signedIn());
    const run = ok(await s.call('studio_test_run', { draftId: 4, input: 'hi' }));
    assert.deepEqual(s.sdk.calls, ['testRun 4 hi']);
    assert.deepEqual(run, { output: 'ran: hi', remainingDailyRuns: 19 });
  });

  test('a session the server refuses is SessionExpired', async () => {
    const s = await start(signedIn(new Puls3HttpError(401, 'Unauthorized')), { wallet });
    for (const [name, args] of sessionCalls) {
      const result = await s.call(name, args);
      assert.equal(result.isError, true, name);
      assert.equal(result.text, `error: SessionExpired: ${sessionRefused}`, name);
    }
  });

  test('a typed server error keeps its code', async () => {
    const s = await start(signedIn(new Puls3ApiError('InvalidHireTransition', 'The hire is not submitted.', null)));
    assert.equal(
      (await s.call('hire_prepare_complete', { hireId: 3 })).text,
      'error: InvalidHireTransition: The hire is not submitted.',
    );
  });

  test('an unreachable server is Unreachable, not Internal', async () => {
    const s = await start(signedIn(new Puls3NetworkError('offline')));
    assert.match((await s.call('studio_test_run', { draftId: 1, input: 'hello' })).text, /^error: Unreachable:/);
  });

  test('another HTTP error is Unreachable', async () => {
    const s = await start(signedIn(new Puls3HttpError(502, 'Bad Gateway')));
    assert.equal(
      (await s.call('hire_prepare_complete', { hireId: 3 })).text,
      'error: Unreachable: https://api.puls3.test/: Bad Gateway',
    );
  });

  test('a session file that cannot be written is SessionFile', async () => {
    const e = Object.assign(new Error('Cannot write'), { code: 'EACCES', path: '/tmp/node-session.json' });
    const s = await start(signedIn(e));
    assert.equal(
      (await s.call('hire_prepare_complete', { hireId: 3 })).text,
      'error: SessionFile: Cannot write: /tmp/node-session.json',
    );
  });

  test('a Node fs error names its path once', async () => {
    const path = '/home/x/.config/puls3/node-session.json';
    const e = Object.assign(new Error(`EACCES: permission denied, open '${path}'`), { code: 'EACCES', path });
    const s = await start(signedIn(e));
    assert.equal(
      (await s.call('hire_prepare_complete', { hireId: 3 })).text,
      `error: SessionFile: EACCES: permission denied, open '${path}'`,
    );
  });

  test('no answer, and no log line, carries a refresh token', async () => {
    // The shape of a refresh token (`sajrt:…`), as an error might quote it.
    const token = 'sajrt:aWQ=:Zml4ZWQ=:cm90YXRpbmc=';
    const s = await start(signedIn(new RangeError(`refresh failed for ${token}`)));
    for (const [name, args] of sessionCalls) {
      const result = await s.call(name, { ...args, wallet });
      assert.equal(result.isError, true, name);
      assert.ok(!result.text.includes('sajrt:'), name);
      assert.match(result.text, /^error: Internal:/, name);
    }
    assert.ok(s.logged.length > 0);
    for (const line of s.logged) assert.ok(!line.includes('aWQ='), line);
  });

  test('a server message quoting a token is redacted', async () => {
    // Defense in depth: typed server errors pass their message through.
    const token = 'sajrt:aWQ=:Zml4ZWQ=:cm90YXRpbmc=';
    const s = await start(signedIn(new Puls3ApiError('HireNotFound', `no hire for ${token}`, null)));
    assert.equal(
      (await s.call('hire_prepare_complete', { hireId: 3 })).text,
      'error: HireNotFound: no hire for sajrt:[redacted]',
    );
  });

  test('studio_test_run without a draft id or an input is refused', async () => {
    const s = await start(signedIn());
    for (const args of [{ input: 'hello' }, { draftId: 1 }, {}]) {
      const result = await s.call('studio_test_run', args);
      assert.equal(result.isError, true, JSON.stringify(args));
    }
    assert.deepEqual(s.sdk.calls, []);
  });
});

test('redactedTokens hides refresh and bearer tokens', () => {
  assert.equal(redactedTokens('failed for sajrt:aWQ=:Zml4ZWQ=:cm90YXRpbmc= at x'), 'failed for sajrt:[redacted] at x');
  assert.equal(redactedTokens('authorization: Bearer eyJhbGciOi.J9.abc-_'), 'authorization: Bearer [redacted]');
  assert.equal(redactedTokens('nothing secret'), 'nothing secret');
});

test('a tool name outside the list is refused', async () => {
  const s = await start(signedIn());
  for (const name of ['hire_fund', 'hire_submit', 'sign', 'catalog_delete']) {
    const result = await s.call(name, {});
    assert.equal(result.isError, true, name);
  }
  assert.deepEqual(s.sdk.calls, []);
});

describe('package rules', () => {
  const sources = (dir: string): string[] =>
    readdirSync(dir, { withFileTypes: true }).flatMap((entry) =>
      entry.isDirectory() ? sources(join(dir, entry.name)) : entry.name.endsWith('.ts') ? [join(dir, entry.name)] : [],
    );
  const withoutComments = (text: string) =>
    text
      .replace(/\/\*[\s\S]*?\*\//g, '')
      .split('\n')
      .filter((line) => !line.trimStart().startsWith('//'))
      .join('\n');

  test('no tool signs, funds or submits a transaction', () => {
    // A call whose name says submit, sign or fund, for example
    // `submitEscrowCall(`, `signTransaction(` or `prepareFund(`.
    const forbidden = /\b\w*(submit|sign|fund)\w*\s*\(/i;
    for (const file of sources('src')) {
      assert.ok(!forbidden.test(withoutComments(readFileSync(file, 'utf8'))), file);
    }
  });

  test('never builds a signer, a key session or a hire that pays', () => {
    for (const file of sources('src')) {
      const code = withoutComments(readFileSync(file, 'utf8'));
      for (const name of ['keypairSigner', 'KeySession', 'hireAgentAs', '.hire(', '.deploy(', '.approve(']) {
        assert.ok(!code.includes(name), `${file}: ${name}`);
      }
      // The SDK is connected with a session at most, never with a signer.
      assert.doesNotMatch(code, /connect\([^)]*signer/, file);
    }
  });

  test('depends only on the npm SDK and the MCP SDK', () => {
    const pkg = JSON.parse(readFileSync('package.json', 'utf8')) as { dependencies: Record<string, string> };
    assert.deepEqual(Object.keys(pkg.dependencies).sort(), ['@modelcontextprotocol/sdk', '@puls3_org/sdk']);
  });
});

test('the binary refuses a PULS3_APP_URL that is not http or https, without printing its user info', () => {
  const run = spawnSync(process.execPath, [join('build-test', 'src', 'bin', 'puls3-mcp.js')], {
    env: { PULS3_API_URL: 'http://localhost:8080/', PULS3_APP_URL: 'ftp://u:s3cret@app.puls3.test/' },
    encoding: 'utf8',
    input: '',
    timeout: 20_000,
  });
  assert.equal(run.status, 64, run.stderr);
  assert.match(run.stderr, /^error: Usage: PULS3_APP_URL must be an absolute http or https URL: /);
  assert.ok(!run.stderr.includes('s3cret'));
});
