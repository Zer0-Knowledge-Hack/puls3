/** #620: `--network`, and nothing of one network used on the other. */
import assert from 'node:assert/strict';
import { mkdir, mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { describe, test } from 'node:test';

import {
  ChainSubmissionFailed,
  Puls3ApiError,
  Puls3HttpError,
  Puls3NetworkError,
  Puls3Timeout,
  SessionRequired,
  SigningRefused,
} from '@puls3_org/sdk';

import { ExitCodes } from '../src/cli.js';
import { fileKeyStore, type SavedKey } from '../src/keys.js';
import { cliNetworks, type NetworkName } from '../src/networks.js';
import { checkSeedIsNew, sessionEnvironment, sessionFileFor, SessionOfAnotherNetwork } from '../src/session_file.js';
import {
  FakeSdk,
  MemoryKeyStore,
  fakeSigner,
  manifest,
  onMainnet,
  puls3,
  session,
  wallet,
  withMainnet,
  type Ran,
} from './support.js';

const mainnetPassphrase = cliNetworks.mainnet.sdk.passphrase;
const mainnetUrl = withMainnet.mainnet.apiUrl!;

function storeWith(...networks: NetworkName[]): MemoryKeyStore {
  const store = new MemoryKeyStore();
  for (const network of networks) {
    store.keys.set(network, { name: network, network, publicKey: wallet, secretKey: 'SKEY', createdAt: '' });
  }
  return store;
}

/** Nothing left the machine but, at most, the question about the network. */
function sentNothing(run: Ran): void {
  assert.deepEqual(run.connected, []);
  assert.deepEqual(run.requests, []);
  assert.equal(run.out, '');
}

/** Every command that reads or writes a network. */
const networkCommands: string[][] = [
  ['catalog', 'list'],
  ['catalog', 'get', 'agt-001'],
  ['hire', 'get', '12', '--wallet', wallet],
  ['hire', 'prepare-complete', '12'],
  ['hire', 'prepare-reject', '12', '--reason', 'no'],
  ['studio', 'drafts'],
  ['studio', 'create', '--manifest', 'agent.json'],
  ['studio', 'update', '--draft', '12', '--revision', '3', '--manifest', 'agent.json'],
  ['studio', 'test-run', '--draft', '12', '--input', 'x'],
  ['studio', 'hire-as', '--as', '12', '--agent', '7', '--input', 'x', '--budget', '0.5'],
  ['studio', 'deploy', '--draft', '12', '--yes'],
];
const files = { 'agent.json': JSON.stringify(manifest()) };
const secretOf = {
  testnet: { PULS3_SECRET_KEY: 'SKEY' },
  mainnet: { PULS3_SECRET_KEY: 'SKEY', PULS3_NETWORK: 'public' },
};

describe('--network', () => {
  for (const command of networkCommands) {
    const title = command.slice(0, 2).join(' ');

    test(`${title} works on testnet without it, and on mainnet with it`, async () => {
      const sdk = new FakeSdk();
      sdk.agents = [{ ...(await new FakeSdk().getHire(1, wallet)).agent }];
      const plain = await puls3(command, { sdk, files, networks: withMainnet, environment: secretOf.testnet });
      assert.equal(plain.code, ExitCodes.ok, plain.err);
      assert.deepEqual(plain.networks, ['testnet']);
      assert.equal(plain.connected[0]!.apiUrl, cliNetworks.testnet.apiUrl);
      assert.match(plain.out, /^network {6}testnet\n/);

      const main = await puls3([...command, '--network', 'mainnet'], {
        ...onMainnet,
        sdk,
        files,
        environment: secretOf.mainnet,
      });
      assert.equal(main.code, ExitCodes.ok, main.err);
      assert.deepEqual(main.networks, ['mainnet']);
      assert.equal(main.connected[0]!.apiUrl, mainnetUrl);
      assert.match(main.out, /^network {6}mainnet\n/);
    });

    test(`${title} says that mainnet is not available, and sends nothing`, async () => {
      const run = await puls3([...command, '--network', 'mainnet'], { files, environment: secretOf.mainnet });
      assert.equal(run.code, ExitCodes.unavailable);
      assert.equal(run.err, 'error: NetworkUnavailable: Network "mainnet" is not available.\n');
      sentNothing(run);
      assert.deepEqual(run.health, []);
    });
  }

  test('whoami and keys create are refused too while mainnet is not available', async () => {
    for (const command of [['whoami'], ['keys', 'create']]) {
      const keys = new MemoryKeyStore();
      const run = await puls3([...command, '--network', 'mainnet'], { keys });
      assert.equal(run.code, ExitCodes.unavailable);
      assert.equal(run.err, 'error: NetworkUnavailable: Network "mainnet" is not available.\n');
      sentNothing(run);
      assert.equal(keys.keys.size, 0);
    }
  });

  test('--api does not make an unavailable network available', async () => {
    const run = await puls3(['--api', 'https://other.test/', '--network', 'mainnet', 'catalog', 'list']);
    assert.equal(run.code, ExitCodes.unavailable);
    sentNothing(run);
  });

  test('a network with contracts and no public server needs a URL', async () => {
    const networks = { ...withMainnet, mainnet: { ...withMainnet.mainnet, apiUrl: null } };
    const without = await puls3(['catalog', 'list', '--network', 'mainnet'], { ...onMainnet, networks });
    assert.equal(without.err, 'error: NetworkUnavailable: Network "mainnet" is not available.\n');
    const own = await puls3(['--api', 'https://own.test/', 'catalog', 'list', '--network', 'mainnet'], {
      ...onMainnet,
      networks,
    });
    assert.equal(own.code, ExitCodes.ok, own.err);
    assert.equal(own.connected[0]!.apiUrl, 'https://own.test/');
  });

  test('a name that is no network is not available', async () => {
    const run = await puls3(['catalog', 'list', '--network', 'futurenet']);
    assert.equal(run.code, ExitCodes.unavailable);
    assert.equal(run.err, 'error: NetworkUnavailable: Network "futurenet" is not available.\n');
    sentNothing(run);
  });

  test('goes before or after the command, and two different values are refused', async () => {
    const before = await puls3(['--network', 'mainnet', 'catalog', 'list'], onMainnet);
    assert.deepEqual(before.networks, ['mainnet']);
    const both = await puls3(['--network', 'testnet', 'catalog', 'list', '--network', 'mainnet'], onMainnet);
    assert.equal(both.code, ExitCodes.usage);
    sentNothing(both);
  });

  test('is refused by the commands that have no network', async () => {
    for (const command of [
      ['run', '--manifest', 'agent.json', '--input', 'x'],
      ['keys', 'list'],
      ['keys', 'remove', 'testnet'],
    ]) {
      const keys = storeWith('testnet');
      const run = await puls3(['--network', 'testnet', ...command], { files, keys });
      assert.equal(run.code, ExitCodes.usage);
      assert.match(run.err, /takes no --network/);
      assert.equal(keys.keys.size, 1);
    }
  });

  test('a prepared transaction has one network line, and its passphrase apart', async () => {
    for (const command of [
      ['hire', 'prepare-complete', '12'],
      ['hire', 'prepare-reject', '12', '--reason', 'no'],
    ]) {
      const run = await puls3(command);
      assert.deepEqual(run.out.match(/^network .*$/gm), ['network      testnet']);
      assert.match(run.out, /^passphrase   Test SDF Network ; September 2015$/m);
    }
  });

  test('--json keeps stdout one document and states the network on stderr', async () => {
    const run = await puls3(['--json', 'catalog', 'list']);
    assert.deepEqual(JSON.parse(run.out), []);
    assert.equal(run.err, 'network      testnet\n');
  });
});

describe("the server's network", () => {
  test('is asked before anything else, with no session, key or input', async () => {
    const run = await puls3(['catalog', 'list']);
    assert.deepEqual(run.health, ['https://puls3-testnet.api.serverpod.space/health/check']);
  });

  for (const command of networkCommands) {
    test(`${command.slice(0, 2).join(' ')} sends nothing to a server of the other network`, async () => {
      const run = await puls3(command, { files, environment: secretOf.testnet, serverPassphrase: mainnetPassphrase });
      assert.equal(run.code, ExitCodes.usage);
      assert.match(run.err, /^error: ServerNetworkMismatch: .* is on mainnet, and this command is for testnet\./);
      sentNothing(run);
    });
  }

  test('a testnet server is refused with --network mainnet', async () => {
    const run = await puls3(['catalog', 'list', '--network', 'mainnet'], { networks: withMainnet });
    assert.equal(run.code, ExitCodes.usage);
    assert.match(run.err, /is on testnet, and this command is for mainnet/);
    sentNothing(run);
  });

  test('a server that states none is accepted on testnet and refused on mainnet', async () => {
    const testnet = await puls3(['catalog', 'list'], { serverPassphrase: null });
    assert.equal(testnet.code, ExitCodes.ok, testnet.err);
    const older = await puls3(['catalog', 'list'], { healthRespond: () => Response.json({ version: '1.0.0' }) });
    assert.equal(older.code, ExitCodes.ok, older.err);
    const mainnet = await puls3(['catalog', 'list', '--network', 'mainnet'], { ...onMainnet, serverPassphrase: null });
    assert.equal(mainnet.code, ExitCodes.usage);
    assert.match(mainnet.err, /does not state its network/);
    sentNothing(mainnet);
  });

  test('an unknown or unreadable network never counts as testnet', async () => {
    for (const networkPassphrase of ['Some Network', '', 7]) {
      const run = await puls3(['catalog', 'list'], { healthRespond: () => Response.json({ networkPassphrase }) });
      assert.equal(run.code, ExitCodes.usage);
      assert.match(run.err, /is on another network/);
      sentNothing(run);
    }
  });

  test('a server that cannot answer is Unreachable, and nothing else is sent', async () => {
    for (const healthRespond of [() => new Response('busy', { status: 503 }), () => new Response('<html>')]) {
      const run = await puls3(['studio', 'drafts'], { healthRespond });
      assert.equal(run.code, ExitCodes.unavailable);
      assert.match(run.err, /^error: Unreachable: https:\/\/puls3-testnet/);
      sentNothing(run);
    }
  });

  test('whoami reports a server of the other network without signing in', async () => {
    const run = await puls3(['whoami', '--key', 'testnet'], {
      keys: storeWith('testnet'),
      serverPassphrase: mainnetPassphrase,
      respond: () => new Response('{}', { status: 404 }),
    });
    assert.match(run.out, /^key sign-in     refused: the server at .* is on mainnet/m);
    assert.deepEqual(run.connected, []);
  });
});

describe('keys of one network', () => {
  test('a saved key is refused on the other network, and the error says why', async () => {
    const cases: [string[], NetworkName, NetworkName][] = [
      [
        ['studio', 'deploy', '--draft', '12', '--yes', '--key', 'testnet', '--network', 'mainnet'],
        'testnet',
        'mainnet',
      ],
      [['studio', 'drafts', '--key', 'mainnet'], 'mainnet', 'testnet'],
      [['whoami', '--key', 'mainnet'], 'mainnet', 'testnet'],
    ];
    for (const [args, own, chosen] of cases) {
      const run = await puls3(args, {
        networks: withMainnet,
        serverPassphrase: withMainnet[chosen].sdk.passphrase,
        keys: storeWith('testnet', 'mainnet'),
      });
      assert.equal(run.code, ExitCodes.missingCredential);
      assert.match(run.err, new RegExp(`KeyNetworkMismatch: the saved key ${own} is for ${own}, .* for ${chosen}\\.`));
      sentNothing(run);
      assert.deepEqual(run.health, []);
    }
  });

  test('PULS3_SECRET_KEY is a testnet key unless PULS3_NETWORK says public (ADR-0017)', async () => {
    const deploy = ['studio', 'deploy', '--draft', '12', '--yes'];
    const onMain = await puls3([...deploy, '--network', 'mainnet'], { ...onMainnet, environment: secretOf.testnet });
    assert.equal(onMain.code, ExitCodes.missingCredential);
    assert.match(onMain.err, /^error: KeyNetworkMismatch: PULS3_SECRET_KEY is not a mainnet key/);
    sentNothing(onMain);
    const onTest = await puls3(deploy, { environment: secretOf.mainnet });
    assert.match(onTest.err, /^error: KeyNetworkMismatch: PULS3_SECRET_KEY is not a testnet key/);
    sentNothing(onTest);
  });

  test('a secret pasted in PULS3_NETWORK is not printed', async () => {
    const run = await puls3(['studio', 'deploy', '--draft', '12'], {
      environment: { PULS3_SECRET_KEY: 'SKEY', PULS3_NETWORK: 'SPASTED' },
    });
    assert.equal(run.code, ExitCodes.missingCredential);
    assert.ok(!run.err.includes('SPASTED'));
  });

  test('the signer is made for the network of the key', async () => {
    const made: string[] = [];
    const signerOf = (_: string, network: string) => {
      made.push(network);
      return fakeSigner();
    };
    const keys = storeWith('testnet', 'mainnet');
    await puls3(['studio', 'drafts', '--key', 'testnet'], { keys, signerOf });
    await puls3(['studio', 'drafts', '--key', 'mainnet', '--network', 'mainnet'], { ...onMainnet, keys, signerOf });
    assert.deepEqual(made, ['testnet', 'public']);
  });

  test('keys create --network mainnet saves a mainnet key and funds nothing', async () => {
    const keys = new MemoryKeyStore();
    const run = await puls3(['keys', 'create', '--network', 'mainnet'], {
      ...onMainnet,
      keys,
      newSecret: () => 'SKEY',
    });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.equal(keys.keys.get('mainnet')!.network, 'mainnet');
    assert.deepEqual(run.requests, []);
    assert.match(run.out, /^Created key mainnet for mainnet\.$/m);
    assert.match(run.out, /^funded          no: send XLM/m);
    assert.ok(!run.out.includes('SKEY'));
  });

  test('a key that cannot be read can still be removed', async () => {
    const keys = storeWith('testnet');
    keys.read = async () => {
      throw Object.assign(new Error('EACCES'), { code: 'EACCES' });
    };
    const run = await puls3(['keys', 'remove', 'testnet'], { keys });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.equal(keys.keys.size, 0);
  });

  test('--testnet contradicts --network mainnet', async () => {
    const keys = new MemoryKeyStore();
    const run = await puls3(['keys', 'create', '--testnet', '--network', 'mainnet'], { ...onMainnet, keys });
    assert.equal(run.code, ExitCodes.usage);
    assert.equal(keys.keys.size, 0);
  });

  test('whoami reads the balance on the chosen network', async () => {
    const run = await puls3(['--json', 'whoami', '--network', 'mainnet', '--key', 'mainnet'], {
      ...onMainnet,
      keys: storeWith('mainnet'),
      respond: () => Response.json({ balances: [{ asset_type: 'native', balance: '3.0' }] }),
    });
    assert.equal(run.requests[0]!.url, `https://horizon.stellar.org/accounts/${wallet}`);
    const shown = JSON.parse(run.out) as Record<string, unknown>;
    assert.equal(shown['network'], 'mainnet');
    assert.equal(shown['mainnetXlm'], '3.0');
  });

  test('on disk: a key keeps its network, one from before #620 is testnet, an unknown one is not used', async () => {
    const directory = await mkdtemp(join(tmpdir(), 'puls3-keys-'));
    try {
      const store = fileKeyStore(directory);
      const key: SavedKey = { name: 'main', network: 'mainnet', publicKey: wallet, secretKey: 'SKEY', createdAt: '' };
      await store.create(key);
      assert.equal((await store.read('main'))!.network, 'mainnet');
      const { network: _, ...old } = { ...key, name: 'old' };
      await writeFile(join(directory, 'old.json'), JSON.stringify(old));
      assert.equal((await store.read('old'))!.network, 'testnet');
      await writeFile(join(directory, 'odd.json'), JSON.stringify({ ...key, name: 'odd', network: 'futurenet' }));
      assert.equal(await store.read('odd'), null);
    } finally {
      await rm(directory, { recursive: true });
    }
  });
});

describe('sessions of one network', () => {
  const base = join('config', 'node-session.json');

  test('each network and server has its own file, and the existing one is testnet', () => {
    assert.equal(sessionFileFor(base, 'testnet', cliNetworks.testnet.apiUrl!), base);
    assert.equal(sessionFileFor(base, 'testnet', 'https://puls3-testnet.api.serverpod.space'), base);
    const others = [
      sessionFileFor(base, 'testnet', 'http://localhost:8080/'),
      sessionFileFor(base, 'testnet', 'http://localhost:8081/'),
      sessionFileFor(base, 'mainnet', cliNetworks.testnet.apiUrl!),
      sessionFileFor(base, 'mainnet', mainnetUrl),
    ];
    assert.equal(new Set([base, ...others]).size, 5);
    for (const file of others) assert.match(file, /node-session-(testnet|mainnet)-[^\\/:*?"<>|]+\.json$/);
  });

  test('a copied session already used elsewhere is refused before it is sent', async () => {
    const directory = await mkdtemp(join(tmpdir(), 'puls3-session-'));
    try {
      const own = join(directory, 'node-session.json');
      const other = sessionFileFor(own, 'mainnet', mainnetUrl);
      await checkSeedIsNew(own, other, 'token');
      await writeFile(own, JSON.stringify({ seed: 'token', refreshToken: 'rotated' }));
      await assert.rejects(checkSeedIsNew(own, other, ' token '), SessionOfAnotherNetwork);
      await checkSeedIsNew(own, own, 'token');
      await checkSeedIsNew(own, other, 'another');
      await checkSeedIsNew(own, other, undefined);
      assert.match(await readFile(own, 'utf8'), /rotated/);
      await checkSeedIsNew(join(directory, 'missing', 'x.json'), other, 'token');
    } finally {
      await rm(directory, { recursive: true });
    }
  });

  test('the CLI opens the file of the network and server, and refuses a session used on another one', async () => {
    const directory = await mkdtemp(join(tmpdir(), 'puls3-session-'));
    try {
      const own = join(directory, 'node-session.json');
      const environment = { PULS3_NODE_SESSION_FILE: own, PULS3_REFRESH_TOKEN: 'token', OTHER: 'kept' };
      const testnetUrl = cliNetworks.testnet.apiUrl!;
      assert.deepEqual(await sessionEnvironment(environment, 'testnet', testnetUrl), environment);
      const onMain = { ...environment, PULS3_MAINNET_REFRESH_TOKEN: 'token' };
      await writeFile(own, JSON.stringify({ seed: 'token', refreshToken: 'rotated' }));
      await assert.rejects(sessionEnvironment(onMain, 'mainnet', mainnetUrl), SessionOfAnotherNetwork);
      await assert.rejects(
        sessionEnvironment(environment, 'testnet', 'http://localhost:8080/'),
        SessionOfAnotherNetwork,
      );
    } finally {
      await rm(directory, { recursive: true });
    }
  });

  test('a newly copied token seeds a session of its own network only', async () => {
    const directory = await mkdtemp(join(tmpdir(), 'puls3-session-'));
    try {
      const own = join(directory, 'node-session.json');
      const testnetOnly = { PULS3_NODE_SESSION_FILE: own, PULS3_REFRESH_TOKEN: 'testnet token' };
      const both = { ...testnetOnly, PULS3_MAINNET_REFRESH_TOKEN: 'mainnet token' };
      const seedOn = async (environment: Record<string, string>, network: NetworkName, url: string) =>
        (await sessionEnvironment(environment, network, url))!['PULS3_REFRESH_TOKEN'];
      // Nothing is saved yet, so only the variable says which network the token is of.
      assert.equal(await seedOn(testnetOnly, 'mainnet', mainnetUrl), undefined);
      assert.equal(await seedOn(both, 'mainnet', mainnetUrl), 'mainnet token');
      assert.equal(await seedOn(both, 'testnet', cliNetworks.testnet.apiUrl!), 'testnet token');
      const mainnetOnly = { PULS3_NODE_SESSION_FILE: own, PULS3_MAINNET_REFRESH_TOKEN: 'mainnet token' };
      assert.equal(await seedOn(mainnetOnly, 'testnet', cliNetworks.testnet.apiUrl!), undefined);
    } finally {
      await rm(directory, { recursive: true });
    }
  });

  test('the catalog needs no session, so it opens none and one of another network does not stop it', async () => {
    for (const command of [
      ['catalog', 'list'],
      ['catalog', 'get', 'agt-001'],
    ]) {
      const sdk = new FakeSdk();
      sdk.agents = [{ ...(await new FakeSdk().getHire(1, wallet)).agent }];
      const run = await puls3(command, { sdk, sessionError: new SessionOfAnotherNetwork('used') });
      assert.equal(run.code, ExitCodes.ok, run.err);
      assert.deepEqual(run.sessions, [false]);
    }
    for (const command of [
      ['studio', 'drafts'],
      ['hire', 'get', '12', '--wallet', wallet],
    ]) {
      const run = await puls3(command, { sessionError: new SessionOfAnotherNetwork('used') });
      assert.equal(run.code, ExitCodes.noSession);
    }
  });

  test('a session file that cannot be read is an error, never "not this session"', async () => {
    const directory = await mkdtemp(join(tmpdir(), 'puls3-session-'));
    try {
      const own = join(directory, 'node-session.json');
      // Reading a directory fails on every platform.
      await mkdir(own);
      await assert.rejects(
        checkSeedIsNew(own, sessionFileFor(own, 'mainnet', mainnetUrl), 'token'),
        /EISDIR|EPERM|EACCES/,
      );
      await rm(own, { recursive: true });
      await writeFile(own, 'not json');
      await checkSeedIsNew(own, sessionFileFor(own, 'mainnet', mainnetUrl), 'token');
    } finally {
      await rm(directory, { recursive: true });
    }
  });

  test('the errors say which network needs a session, and why another one is not used', async () => {
    const missing = new FakeSdk();
    missing.error = new SessionRequired('listDrafts');
    const none = await puls3(['studio', 'drafts', '--network', 'mainnet'], { ...onMainnet, sdk: missing });
    assert.equal(none.code, ExitCodes.noSession);
    assert.match(none.err, /set PULS3_MAINNET_REFRESH_TOKEN\./);
    assert.match(none.err, /None is saved for mainnet on this server, and a session of another network is not used/);

    const used = await puls3(['studio', 'drafts', '--network', 'mainnet'], {
      ...onMainnet,
      connectError: new SessionOfAnotherNetwork('used'),
    });
    assert.equal(used.code, ExitCodes.noSession);
    assert.match(used.err, /^error: SessionOfAnotherNetwork: PULS3_MAINNET_REFRESH_TOKEN .* not used on mainnet/);

    const who = await puls3(['whoami', '--network', 'mainnet'], { ...onMainnet, sdk: missing });
    assert.match(who.out, /set PULS3_MAINNET_REFRESH_TOKEN$/m);

    const refused = new FakeSdk();
    refused.error = new Puls3HttpError(401, 'HTTP 401');
    const unauthorized = await puls3(['studio', 'drafts', '--network', 'mainnet'], { ...onMainnet, sdk: refused });
    assert.match(unauthorized.err, /refused the wallet session on mainnet/);
  });
});

describe('drafts of one network', () => {
  test('an error about a draft names the network in use', async () => {
    const sdk = new FakeSdk();
    sdk.error = new Puls3ApiError('DraftNotFound', 'no draft 12', null);
    const testRun = ['studio', 'test-run', '--draft', '12', '--input', 'x'];
    const testnet = await puls3(testRun, { sdk });
    assert.equal(testnet.err, 'error: DraftNotFound: no draft 12 (network: testnet)\n');
    const mainnet = await puls3([...testRun, '--network', 'mainnet'], { ...onMainnet, sdk });
    assert.equal(mainnet.err, 'error: DraftNotFound: no draft 12 (network: mainnet)\n');
  });

  test('every other error of a Studio command names it too', async () => {
    const refused = new SigningRefused('network', 'refused');
    const errors: unknown[] = [
      refused,
      new ChainSubmissionFailed('PublicationFailed', 'failed'),
      new Puls3Timeout('timed out'),
      new Puls3NetworkError('connection refused'),
      new Puls3HttpError(401, 'HTTP 401'),
      new Puls3HttpError(502, 'HTTP 502'),
      new SessionRequired('listDrafts'),
      new Error('boom'),
    ];
    for (const network of ['testnet', 'mainnet'] as const) {
      const on = network === 'mainnet' ? onMainnet : {};
      const ends = new RegExp(`^error: .* \\(network: ${network}\\)$`, 'm');
      for (const error of errors) {
        const sdk = new FakeSdk();
        sdk.error = error;
        const run = await puls3(['studio', 'drafts', '--network', network], { ...on, sdk });
        assert.match(run.err, ends);
      }
      // Before the SDK is opened.
      const drafts = ['studio', 'drafts', '--network', network];
      const before = [
        await puls3([...drafts, '--key', 'nope'], { ...on, keys: new MemoryKeyStore() }),
        await puls3(drafts, { ...on, healthRespond: () => new Response('', { status: 503 }) }),
        await puls3(drafts, { ...on, serverPassphrase: 'Another Network' }),
        await puls3(['studio', 'create', '--manifest', 'nope.json', '--network', network], on),
        await puls3(['studio', 'test-run', '--network', network], on),
        await puls3(['studio', 'deploy', '--draft', '12', '--network', network], on),
      ];
      for (const run of before) {
        assert.notEqual(run.code, ExitCodes.ok);
        assert.match(run.err, ends);
      }
    }
    // Other commands keep their errors as they were.
    const sdk = new FakeSdk();
    sdk.error = refused;
    assert.doesNotMatch((await puls3(['hire', 'prepare-complete', '12'], { sdk })).err, /\(network: /);
  });
});

describe('publishing on mainnet', () => {
  const deploy = ['studio', 'deploy', '--draft', '12', '--key', 'mainnet', '--network', 'mainnet'];
  const ready = () => {
    const sdk = new FakeSdk();
    sdk.deployStates = [session('active')];
    return { ...onMainnet, sdk, keys: storeWith('mainnet', 'testnet') };
  };

  test('asks first, and says that real USDC is involved, to try testnet and that drafts are not copied', async () => {
    const options = ready();
    const run = await puls3(deploy, { ...options, answer: true });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.deepEqual(run.asked, ['Publish draft 12 on mainnet? [y/N] ']);
    assert.match(run.err, /real USDC/);
    assert.match(run.err, /Try the agent on testnet first/);
    assert.match(run.err, /Drafts are not copied between networks/);
    assert.deepEqual(options.sdk.calls, ['deploy 12']);
  });

  test('declined: nothing is sent, not even the question about the network', async () => {
    const run = await puls3(deploy, { ...ready(), answer: false });
    assert.equal(run.code, ExitCodes.declined);
    assert.match(run.err, /^error: Declined: /m);
    sentNothing(run);
    assert.deepEqual(run.health, []);
  });

  test('--yes deploys without asking, with or without a terminal', async () => {
    for (const terminal of [{ answer: false }, {}]) {
      const run = await puls3([...deploy, '--yes'], { ...ready(), ...terminal });
      assert.equal(run.code, ExitCodes.ok, run.err);
      assert.deepEqual(run.asked, []);
    }
  });

  test('without a terminal and without --yes it refuses and sends nothing', async () => {
    const run = await puls3(deploy, ready());
    assert.equal(run.code, ExitCodes.usage);
    assert.match(run.err, /^error: ConfirmationRequired: .*--yes/);
    sentNothing(run);
    assert.deepEqual(run.health, []);
  });

  test('testnet asks for no confirmation, and neither does another command on mainnet', async () => {
    const testnet = await puls3(['studio', 'deploy', '--draft', '12', '--key', 'testnet'], {
      ...ready(),
      serverPassphrase: cliNetworks.testnet.sdk.passphrase,
      answer: false,
    });
    assert.equal(testnet.code, ExitCodes.ok, testnet.err);
    assert.deepEqual(testnet.asked, []);
    const drafts = await puls3(['studio', 'drafts', '--key', 'mainnet', '--network', 'mainnet'], ready());
    assert.equal(drafts.code, ExitCodes.ok, drafts.err);
  });
});
