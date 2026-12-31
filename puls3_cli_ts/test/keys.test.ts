/** #468: local test keys, `--key`, `whoami`, and errors that say what was pasted. */
import assert from 'node:assert/strict';
import { mkdtemp, rm, stat } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { describe, test } from 'node:test';

import { SessionRequired, SigningRefused } from '@puls3_org/sdk';

import { ExitCodes } from '../src/cli.js';
import {
  classifySecret,
  encodeSecretSeed,
  fileKeyStore,
  isKeyName,
  KeyExists,
  keysDirectory,
  shortAddress,
} from '../src/keys.js';
import { FakeSdk, MemoryKeyStore, api, fakeSigner, otherWallet, puls3, wallet } from './support.js';

/** A secret the fake signer maps to [otherWallet]. Never printed. */
const secret = 'SBADKEY';
const session = 'sajrt:aWQ=:Zml4ZWQ=:cm90YXRpbmc=';

/** A signer factory that refuses anything that is not an S… key, as `keypairSigner` does. */
const strictSigner = (value: string) => {
  if (!value.startsWith('S')) throw new TypeError('not a secret key');
  return fakeSigner(value === secret ? otherWallet : wallet);
};

const friendbotOk = () => new Response('{"successful":true}', { status: 200 });
const horizon = (balance: string | null) => () =>
  balance === null
    ? new Response('{"status":404}', { status: 404 })
    : new Response(JSON.stringify({ balances: [{ asset_type: 'native', balance }] }), { status: 200 });

function storeWith(name = 'testnet', key = secret, publicKey = otherWallet): MemoryKeyStore {
  const store = new MemoryKeyStore();
  store.keys.set(name, { name, network: 'testnet', publicKey, secretKey: key, createdAt: '2026-12-01T00:00:00.000Z' });
  return store;
}

const noSecret = (text: string) => {
  assert.ok(!text.includes(secret), 'the secret reached the output');
  assert.ok(!text.includes('SKEYSEED'), 'the secret reached the output');
};

describe('keys create --testnet', () => {
  test('saves a key, funds it with Friendbot and prints only its public address', async () => {
    const keys = new MemoryKeyStore();
    const run = await puls3(['keys', 'create', '--testnet'], {
      keys,
      newSecret: () => 'SKEYSEED',
      respond: friendbotOk,
    });
    assert.equal(run.code, ExitCodes.ok, run.err);
    const saved = keys.keys.get('testnet')!;
    assert.equal(saved.secretKey, 'SKEYSEED');
    assert.equal(saved.publicKey, wallet);
    assert.equal(saved.network, 'testnet');
    assert.equal(run.requests.length, 1);
    assert.equal(run.requests[0]!.url, `https://friendbot.stellar.org/?addr=${wallet}`);
    assert.match(run.out, new RegExp(`public address  ${wallet}`));
    assert.match(run.out, /the secret is never printed/);
    assert.match(run.out, /Next: puls3 studio create --manifest <file\.json> --key testnet/);
    noSecret(run.out + run.err);
    assert.equal(run.connected.length, 0, 'keys create needs no server');
  });

  test('--name picks the name, and --json prints no secret', async () => {
    const keys = new MemoryKeyStore();
    const run = await puls3(['--json', 'keys', 'create', '--testnet', '--name', 'laptop'], {
      keys,
      newSecret: () => 'SKEYSEED',
      respond: friendbotOk,
    });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.deepEqual(JSON.parse(run.out), {
      name: 'laptop',
      network: 'testnet',
      publicKey: wallet,
      file: '/home/x/.config/puls3/keys/laptop.json',
      funded: true,
    });
    noSecret(run.out + run.err);
  });

  test('without a network it is a testnet key (#620)', async () => {
    const keys = new MemoryKeyStore();
    const run = await puls3(['keys', 'create'], { keys, newSecret: () => 'SKEYSEED', respond: friendbotOk });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.equal(keys.keys.get('testnet')!.network, 'testnet');
    assert.equal(run.requests.length, 1);
  });

  test('an existing name is never overwritten', async () => {
    const keys = storeWith('testnet');
    const run = await puls3(['keys', 'create', '--testnet'], {
      keys,
      newSecret: () => 'SKEYSEED',
      respond: friendbotOk,
    });
    assert.equal(run.code, ExitCodes.usage);
    assert.match(run.err, /^error: KeyExists: a key named testnet already exists/);
    assert.equal(keys.keys.get('testnet')!.secretKey, secret);
    assert.equal(run.requests.length, 0);
  });

  test('a name that is not lowercase letters, digits and dashes is refused', async () => {
    for (const name of ['My Key', '../x', 'a'.repeat(33), '-x']) {
      const run = await puls3(['keys', 'create', '--testnet', '--name', name], { newSecret: () => 'SKEYSEED' });
      assert.equal(run.code, ExitCodes.usage, name);
    }
  });

  test('if Friendbot fails the key is kept, with a warning and exit 69', async () => {
    const keys = new MemoryKeyStore();
    const run = await puls3(['keys', 'create', '--testnet'], {
      keys,
      newSecret: () => 'SKEYSEED',
      respond: () => new Response('busy', { status: 503 }),
    });
    assert.equal(run.code, ExitCodes.unavailable);
    assert.ok(keys.keys.has('testnet'));
    assert.match(run.err, /Friendbot did not fund/);
    noSecret(run.out + run.err);
  });
});

describe('keys list and keys remove', () => {
  test('list shows names and public addresses, never a secret', async () => {
    const keys = storeWith('testnet');
    const run = await puls3(['keys', 'list'], { keys });
    assert.equal(run.code, ExitCodes.ok);
    assert.match(run.out, /^1 key in /);
    assert.match(run.out, new RegExp(`testnet\\s+testnet\\s+${otherWallet}`));
    noSecret(run.out);
  });

  test('remove deletes one key; an unknown name exits 78', async () => {
    const keys = storeWith('testnet');
    const removed = await puls3(['keys', 'remove', 'testnet'], { keys });
    assert.equal(removed.code, ExitCodes.ok);
    assert.equal(keys.keys.size, 0);
    const again = await puls3(['keys', 'remove', 'testnet'], { keys });
    assert.equal(again.code, ExitCodes.missingCredential);
    assert.match(again.err, /^error: KeyNotFound/);
  });
});

describe('--key on the Studio commands', () => {
  test('studio deploy --key signs with the saved key, with no secret in the environment', async () => {
    const sdk = new FakeSdk();
    const run = await puls3(['studio', 'deploy', '--draft', '12', '--key', 'testnet'], {
      sdk,
      keys: storeWith(),
      environment: api,
    });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.deepEqual(run.connected, [{ apiUrl: 'https://api.puls3.test/', signer: true }]);
    assert.deepEqual(sdk.calls, ['deploy 12']);
    noSecret(run.out + run.err);
  });

  test('PULS3_KEY_NAME names the key for studio deploy', async () => {
    const run = await puls3(['studio', 'deploy', '--draft', '12'], {
      keys: storeWith('laptop'),
      environment: { ...api, PULS3_KEY_NAME: 'laptop' },
    });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.deepEqual(run.connected, [{ apiUrl: 'https://api.puls3.test/', signer: true }]);
  });

  test('studio create, drafts and test-run sign in with the key only when --key is given', async () => {
    const files = { 'agent.json': JSON.stringify((await import('./support.js')).manifest()) };
    const withKey = await puls3(['studio', 'create', '--manifest', 'agent.json', '--key', 'testnet'], {
      keys: storeWith(),
      environment: api,
      files,
    });
    assert.equal(withKey.code, ExitCodes.ok, withKey.err);
    assert.deepEqual(withKey.connected, [{ apiUrl: 'https://api.puls3.test/', signer: true }]);

    for (const args of [
      ['studio', 'drafts', '--key', 'testnet'],
      ['studio', 'test-run', '--draft', '3', '--input', 'hi', '--key', 'testnet'],
    ]) {
      const run = await puls3(args, { keys: storeWith(), environment: api });
      assert.equal(run.code, ExitCodes.ok, run.err);
      assert.deepEqual(run.connected, [{ apiUrl: 'https://api.puls3.test/', signer: true }], args.join(' '));
    }

    // Without --key the app session is used, even with a key name in the environment.
    const without = await puls3(['studio', 'drafts'], {
      keys: storeWith(),
      environment: { ...api, PULS3_KEY_NAME: 'testnet', PULS3_SECRET_KEY: secret },
    });
    assert.deepEqual(without.connected, [{ apiUrl: 'https://api.puls3.test/', signer: false }]);
  });

  test('on a server that is not on Stellar testnet, the key refuses to sign in (#468 criterion 2)', async () => {
    // The SDK is pinned to testnet: checkChallenge refuses another network's
    // passphrase before the key signs the challenge. The CLI reports it.
    const sdk = new FakeSdk();
    sdk.error = new SigningRefused(
      'network',
      'the server prepared it for "Public Global Stellar Network ; September 2015"',
    );
    const run = await puls3(['studio', 'drafts', '--key', 'testnet'], { sdk, keys: storeWith(), environment: api });
    assert.equal(run.code, ExitCodes.serverError);
    assert.match(run.err, /^error: SigningRefused: Refused to sign \(network\)/);
  });

  test('an unknown --key exits 78 before connecting', async () => {
    const run = await puls3(['studio', 'deploy', '--draft', '12', '--key', 'nope'], { environment: api });
    assert.equal(run.code, ExitCodes.missingCredential);
    assert.match(run.err, /^error: KeyNotFound: no saved key named nope\. See `puls3 keys list`/);
    assert.equal(run.connected.length, 0);
  });

  test('a saved key for another wallet than PULS3_WALLET exits 77 and names both', async () => {
    const run = await puls3(['studio', 'deploy', '--draft', '12', '--key', 'testnet'], {
      keys: storeWith(),
      environment: { ...api, PULS3_WALLET: wallet },
    });
    assert.equal(run.code, ExitCodes.noSession);
    assert.match(run.err, new RegExp(`the key is for ${otherWallet}, but PULS3_WALLET is ${wallet}`));
    assert.equal(run.connected.length, 0);
  });
});

describe('PULS3_SECRET_KEY errors say what was pasted', () => {
  test('a CLI session: says so, never echoes it, sends nothing', async () => {
    const run = await puls3(['studio', 'deploy', '--draft', '12'], {
      environment: { ...api, PULS3_SECRET_KEY: session },
      signerOf: strictSigner,
    });
    assert.equal(run.code, ExitCodes.missingCredential);
    assert.match(run.err, /holds a CLI session from the app \(sajrt:…\), not a secret key/);
    assert.match(run.err, /puls3 keys create --testnet/);
    assert.ok(!run.err.includes('aWQ='), 'the session reached the output');
    assert.equal(run.connected.length, 0);
  });

  test('a public address: says so, shortened', async () => {
    const run = await puls3(['studio', 'deploy', '--draft', '12'], {
      environment: { ...api, PULS3_SECRET_KEY: wallet },
      signerOf: strictSigner,
    });
    assert.equal(run.code, ExitCodes.missingCredential);
    assert.match(run.err, new RegExp(`holds a public address \\(${shortAddress(wallet)}\\), not a secret key`));
    assert.equal(run.connected.length, 0);
  });

  test('anything else keeps the plain InvalidSecretKey', async () => {
    const run = await puls3(['studio', 'deploy', '--draft', '12'], {
      environment: { ...api, PULS3_SECRET_KEY: 'not-a-key' },
      signerOf: strictSigner,
    });
    assert.equal(
      run.err,
      'error: InvalidSecretKey: PULS3_SECRET_KEY is not a valid S... key. Nothing was sent. (network: testnet)\n',
    );
  });

  test('no key at all points to --key and PULS3_SECRET_KEY', async () => {
    const run = await puls3(['studio', 'deploy', '--draft', '12'], { environment: api });
    assert.equal(run.code, ExitCodes.missingCredential);
    assert.match(run.err, /pass --key <name> .* or set PULS3_SECRET_KEY/);
  });
});

describe('whoami', () => {
  test('with a key, it checks the key sign-in the Studio commands use, a match and its XLM', async () => {
    const run = await puls3(['whoami', '--key', 'testnet'], {
      keys: storeWith(),
      environment: { ...api, PULS3_WALLET: otherWallet },
      respond: horizon('10000.0000000'),
    });
    assert.equal(run.code, ExitCodes.ok, run.err);
    // No app session is needed: with --key the Studio commands sign in with the key.
    assert.match(run.out, /^key sign-in     works$/m);
    assert.match(run.out, new RegExp(`^key             ${otherWallet} \\(saved key testnet\\)$`, 'm'));
    assert.match(run.out, /^match           yes$/m);
    assert.match(run.out, /^testnet XLM     10000\.0000000$/m);
    assert.equal(run.requests[0]!.url, `https://horizon-testnet.stellar.org/accounts/${otherWallet}`);
    assert.deepEqual(run.connected, [{ apiUrl: 'https://api.puls3.test/', signer: true }]);
    noSecret(run.out + run.err);
  });

  test('without a key, it checks the app session', async () => {
    const run = await puls3(['whoami'], { environment: api });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.match(run.out, /^app session     works$/m);
    assert.deepEqual(run.connected, [{ apiUrl: 'https://api.puls3.test/', signer: false }]);
  });

  test('a server that is not on Stellar testnet refuses the key sign-in, and whoami says so', async () => {
    const sdk = new FakeSdk();
    sdk.error = new SigningRefused(
      'network',
      'the server prepared it for "Public Global Stellar Network ; September 2015"',
    );
    const run = await puls3(['whoami', '--key', 'testnet'], {
      sdk,
      keys: storeWith(),
      environment: api,
      respond: horizon('1.0'),
    });
    assert.equal(run.code, ExitCodes.ok);
    assert.match(
      run.out,
      /^key sign-in     refused: the server at https:\/\/api\.puls3\.test\/ is not on Stellar testnet/m,
    );
  });

  test('a key for another wallet than PULS3_WALLET exits 77', async () => {
    const run = await puls3(['whoami', '--key', 'testnet'], {
      keys: storeWith(),
      environment: { ...api, PULS3_WALLET: wallet },
      respond: horizon('1.0'),
    });
    assert.equal(run.code, ExitCodes.noSession);
    assert.match(run.out, /^match           NO/m);
    assert.match(run.err, /^error: WalletMismatch/);
  });

  test('no app session, and an unfunded declared wallet', async () => {
    const sdk = new FakeSdk();
    sdk.error = new SessionRequired('listDrafts');
    const run = await puls3(['whoami'], {
      sdk,
      environment: { ...api, PULS3_WALLET: otherWallet },
      respond: horizon(null),
    });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.match(run.out, /^app session     none: copy one in the app/m);
    assert.match(run.out, /^key             none$/m);
    assert.match(run.out, /does not exist on testnet yet/);
  });

  test('PULS3_SECRET_KEY is a key too: the key sign-in is checked and no secret is printed', async () => {
    const run = await puls3(['whoami'], {
      environment: { ...api, PULS3_SECRET_KEY: secret },
      respond: horizon('1.0'),
    });
    assert.equal(run.code, ExitCodes.ok, run.err);
    assert.match(run.out, /^key sign-in     works$/m);
    assert.match(run.out, /^key             .* \(PULS3_SECRET_KEY\)$/m);
    noSecret(run.out + run.err);
  });

  test('without an API URL the sign-in is checked against the public testnet server', async () => {
    const run = await puls3(['whoami'], { environment: {} });
    assert.equal(run.code, ExitCodes.ok);
    assert.deepEqual(
      run.connected.map((c) => c.apiUrl),
      ['https://puls3-testnet.api.serverpod.space/'],
    );
  });

  test('--json', async () => {
    const run = await puls3(['--json', 'whoami', '--key', 'testnet'], {
      keys: storeWith(),
      environment: { ...api, PULS3_WALLET: otherWallet },
      respond: horizon('5.0'),
    });
    assert.deepEqual(JSON.parse(run.out), {
      network: 'testnet',
      sessionKind: 'key sign-in',
      session: 'works',
      sessionWallet: otherWallet,
      key: 'saved key testnet',
      keyWallet: otherWallet,
      match: true,
      testnetXlm: '5.0',
    });
  });
});

describe('the key helpers', () => {
  test('a seed encodes as a 56-character S key', () => {
    const key = encodeSecretSeed(new Uint8Array(32));
    assert.equal(key.length, 56);
    assert.equal(classifySecret(key), 'secretKey');
    assert.throws(() => encodeSecretSeed(new Uint8Array(31)), RangeError);
  });

  test('classifySecret tells a session, an address and a key apart', () => {
    assert.equal(classifySecret(session), 'session');
    assert.equal(classifySecret(wallet), 'publicKey');
    assert.equal(classifySecret('hello'), 'other');
  });

  test('key names', () => {
    assert.ok(isKeyName('testnet') && isKeyName('my-laptop-2'));
    assert.ok(!isKeyName('') && !isKeyName('My') && !isKeyName('a/b') && !isKeyName('-a'));
  });

  test('the keys directory', () => {
    assert.equal(keysDirectory({ PULS3_KEYS_DIR: '/k' }, 'linux'), '/k');
    assert.match(keysDirectory({ APPDATA: 'C:\\Users\\x\\AppData\\Roaming' }, 'win32'), /puls3[\\/]keys$/);
    assert.match(keysDirectory({ XDG_CONFIG_HOME: '/cfg' }, 'linux'), /^[\\/]cfg[\\/]puls3[\\/]keys$/);
  });
});

describe('fileKeyStore, on disk', () => {
  test('writes owner-only files, never overwrites, lists and removes', async () => {
    const dir = await mkdtemp(join(tmpdir(), 'puls3-keys-'));
    try {
      const store = fileKeyStore(join(dir, 'keys'));
      const key = {
        name: 'qa',
        network: 'testnet' as const,
        publicKey: wallet,
        secretKey: 'SKEYSEED',
        createdAt: 'now',
      };
      const file = await store.create(key);
      if (process.platform !== 'win32') {
        // Windows does not apply POSIX modes; CI runs this on Linux.
        assert.equal((await stat(file)).mode & 0o777, 0o600);
        assert.equal((await stat(join(dir, 'keys'))).mode & 0o777, 0o700);
      }
      await assert.rejects(store.create({ ...key, secretKey: 'SOTHER' }), KeyExists);
      assert.equal((await store.read('qa'))!.secretKey, 'SKEYSEED');
      assert.deepEqual(
        (await store.list()).map((k) => k.name),
        ['qa'],
      );
      assert.equal(await store.read('nope'), null);
      assert.equal(await store.remove('qa'), true);
      assert.equal(await store.remove('qa'), false);
      assert.deepEqual(await store.list(), []);
    } finally {
      await rm(dir, { recursive: true, force: true });
    }
  });
});
