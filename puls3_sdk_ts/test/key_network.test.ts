import assert from 'node:assert/strict';
import { inspect } from 'node:util';
import { describe, it } from 'node:test';

import { Keypair, Networks, StrKey } from '@stellar/stellar-base';

import { KeyNetworkMismatch, NetworkUnavailable, SigningRefused } from '../src/errors.js';
import { checkChallenge, checkPreparedAuthorization, checkPreparedTransaction } from '../src/guard.js';
import { KeySession } from '../src/key_session.js';
import type { Puls3KeyNetwork } from '../src/key_network.js';
import { MAINNET, TESTNET, withNetwork, type Puls3Network } from '../src/network.js';
import { Puls3Sdk } from '../src/sdk.js';
import { keypairSigner, keypairSignerFromEnvironment, type Puls3Signer } from '../src/signer.js';
import {
  addressAuth,
  agentWallet,
  builder,
  challenge,
  envelope,
  escrowCall,
  otherContract,
  prepared,
  server,
  setAgentWalletCall,
} from './chain.js';
import { fakeTransport } from './support.js';

const contract = (byte: number) => StrKey.encodeContract(Buffer.alloc(32, byte));
const sandboxPassphrase = 'Local Sandbox ; December 2026';

/** A complete public network, as a caller has to spell it out today. */
const publicValues = {
  escrow: contract(1),
  identityRegistry: contract(2),
  reputationRegistry: contract(3),
  usdc: contract(4),
  registrationOrigin: 'https://puls3.example',
  serverSigningKey: server.publicKey(),
  homeDomain: 'puls3.example',
  webAuthDomain: 'puls3.example',
  rpcUrl: 'https://rpc.example',
};
const mainnet = withNetwork(publicValues, MAINNET);
const testnet = withNetwork({
  serverSigningKey: server.publicKey(),
  homeDomain: 'puls3.example',
  webAuthDomain: 'puls3.example',
});
const sandbox = withNetwork({ passphrase: sandboxPassphrase }, testnet);

const signerOn = (network?: Puls3KeyNetwork): Puls3Signer =>
  keypairSigner(builder.secret(), network === undefined ? {} : { network });

const custom = (passphrase: string): Puls3KeyNetwork => ({ kind: 'custom', passphrase });

/** The three things a key signs, each valid for [network] but for the key. */
const checks: Record<string, (key: Puls3Signer, network: Puls3Network) => unknown> = {
  'a transaction': (key, network) => {
    const call = { ...escrowCall('complete'), contract: network.escrow };
    return checkPreparedTransaction(
      prepared('complete', {
        networkPassphrase: network.passphrase,
        unsignedTransactionXdr: envelope(call, { passphrase: network.passphrase }),
      }),
      { purpose: 'complete', jobId: 35n },
      key,
      network,
    );
  },
  'an authorization': (key, network) => {
    const call = { ...setAgentWalletCall(31, agentWallet), contract: network.identityRegistry };
    return checkPreparedAuthorization(
      prepared('setAgentWallet', {
        networkPassphrase: network.passphrase,
        authorizationEntryXdr: addressAuth(builder.publicKey(), call).toXDR('base64'),
        signatureExpirationLedger: 1_100,
      }),
      { agentId: 31, agentWallet },
      key,
      network,
      1_000,
    );
  },
  'a login challenge': (key, network) => checkChallenge(challenge({ passphrase: network.passphrase }), key, network),
};

function mismatch(run: () => unknown, keyNetwork: string, signingNetwork: string): void {
  assert.throws(run, (error: unknown) => isMismatch(error, keyNetwork, signingNetwork));
}

function isMismatch(error: unknown, keyNetwork: string, signingNetwork: string): true {
  assert.ok(error instanceof KeyNetworkMismatch, `expected KeyNetworkMismatch, got ${String(error)}`);
  assert.ok(error instanceof SigningRefused);
  assert.equal(error.name, 'KeyNetworkMismatch');
  assert.equal(error.code, 'KeyNetworkMismatch');
  assert.equal(error.rule, 'network');
  assert.equal(error.keyNetwork, keyNetwork);
  assert.equal(error.signingNetwork, signingNetwork);
  assert.equal(error.message, `This key belongs to ${keyNetwork} and cannot sign on ${signingNetwork}.`);
  assert.ok(!inspect(error).includes(builder.secret()));
  return true;
}

describe('the network guard (ADR-0017 D2)', () => {
  for (const [what, check] of Object.entries(checks)) {
    describe(what, () => {
      it('testnet key on testnet: signs', () => {
        assert.ok(check(signerOn('testnet'), testnet));
      });

      it('testnet key on mainnet: refused', () => {
        mismatch(() => check(signerOn('testnet'), mainnet), 'testnet', 'public');
      });

      it('mainnet key on mainnet: signs', () => {
        assert.ok(check(signerOn('public'), mainnet));
      });

      it('mainnet key on testnet: refused', () => {
        mismatch(() => check(signerOn('public'), testnet), 'public', 'testnet');
      });

      it('a key with no network keeps signing on testnet, and only there', () => {
        assert.ok(check(signerOn(), testnet));
        mismatch(() => check(signerOn(), mainnet), 'testnet', 'public');
        mismatch(() => check(signerOn(), sandbox), 'testnet', sandboxPassphrase);
      });

      it('a sandbox needs a key that names its passphrase', () => {
        assert.ok(check(signerOn(custom(sandboxPassphrase)), sandbox));
        mismatch(() => check(signerOn('testnet'), sandbox), 'testnet', sandboxPassphrase);
        mismatch(() => check(signerOn('public'), sandbox), 'public', sandboxPassphrase);
        mismatch(() => check(signerOn(custom('Another')), sandbox), 'Another', sandboxPassphrase);
        mismatch(() => check(signerOn(custom(sandboxPassphrase)), testnet), sandboxPassphrase, 'testnet');
        mismatch(() => check(signerOn(custom(sandboxPassphrase)), mainnet), sandboxPassphrase, 'public');
      });

      it("a caller's own signer with a value that is not a network is refused everywhere", () => {
        for (const network of ['mainnet', '', null, {}, { kind: 'custom' }, { kind: 'custom', passphrase: '' }]) {
          const own = { ...signerOn(), network: network as never };
          mismatch(() => check(own, testnet), 'an unknown network', 'testnet');
          mismatch(() => check(own, mainnet), 'an unknown network', 'public');
        }
      });
    });
  }

  it('a bare address counts as a testnet key', () => {
    const p = prepared('complete', { networkPassphrase: Networks.PUBLIC });
    mismatch(
      () => checkPreparedTransaction(p, { purpose: 'complete', jobId: 35n }, builder.publicKey(), mainnet),
      'testnet',
      'public',
    );
  });

  it('still refuses what the server prepared for another network', () => {
    const p = prepared('complete', { networkPassphrase: Networks.TESTNET });
    assert.throws(
      () => checkPreparedTransaction(p, { purpose: 'complete', jobId: 35n }, signerOn('public'), mainnet),
      (error: unknown) =>
        error instanceof SigningRefused && error.code === 'SigningRefused' && error.rule === 'network',
    );
  });

  it('on mainnet refuses a call to a contract outside the configured set', () => {
    for (const other of [otherContract, TESTNET.escrow]) {
      const p = prepared('complete', {
        networkPassphrase: Networks.PUBLIC,
        unsignedTransactionXdr: envelope(
          { ...escrowCall('complete'), contract: other },
          { passphrase: Networks.PUBLIC },
        ),
      });
      assert.throws(
        () => checkPreparedTransaction(p, { purpose: 'complete', jobId: 35n }, signerOn('public'), mainnet),
        (error: unknown) => error instanceof SigningRefused && error.rule === 'call',
      );
    }
  });

  it('checks the mainnet limits again on an object not built by withNetwork', () => {
    for (const broken of [
      { maxFeeStroops: 50_000_001 },
      { serverSigningKey: null },
      { rpcUrl: 'http://rpc.example' },
    ]) {
      assert.throws(
        () => checks['a login challenge']!(signerOn('public'), { ...mainnet, ...broken }),
        (error: unknown) => error instanceof SigningRefused && error.rule === 'network',
      );
    }
  });
});

describe('a wrong key fails before anything is sent', () => {
  const run: Record<string, (sdk: Puls3Sdk) => Promise<unknown>> = {
    deploy: (sdk) => sdk.deploy(1),
    hire: (sdk) => sdk.hire(30, 'x', { maxPrice: 5_000_000 }),
    approve: (sdk) => sdk.approve(1, { result: 'x' }),
    reject: (sdk) => sdk.reject(1, 'no', { result: 'x' }),
    rate: (sdk) => sdk.rate(1, 5, 'x'),
  };
  for (const [name, flow] of Object.entries(run)) {
    it(name, async () => {
      const { transport, calls } = fakeTransport(() => assert.fail('nothing may be sent'));
      const sdk = new Puls3Sdk(transport, { hasSession: true, signer: signerOn(), network: mainnet });
      await assert.rejects(flow(sdk), (error: unknown) => isMismatch(error, 'testnet', 'public'));
      assert.equal(calls.length, 0);
    });
  }

  it('login', async () => {
    const { transport, calls } = fakeTransport(() => assert.fail('nothing may be sent'));
    const session = new KeySession(transport, signerOn('public'), testnet);
    await assert.rejects(session.login(), (error: unknown) => isMismatch(error, 'public', 'testnet'));
    assert.equal(calls.length, 0);
  });
});

describe("a signer's network", () => {
  it('is exposed, and absent when not given', () => {
    assert.equal(signerOn('public').network, 'public');
    assert.equal(signerOn().network, undefined);
  });

  it('must be a known one, and the error does not echo it', () => {
    for (const network of ['mainnet', builder.secret(), null, { kind: 'custom', passphrase: '' }]) {
      assert.throws(
        () => keypairSigner(builder.secret(), { network: network as never }),
        (error: unknown) => error instanceof TypeError && !inspect(error).includes(builder.secret()),
      );
    }
  });

  it('holds when the signer is used without the SDK', async () => {
    const xdr = envelope(escrowCall('complete'));
    const entry = addressAuth(builder.publicKey(), setAgentWalletCall()).toXDR('base64');
    const wrong = (error: unknown) => isMismatch(error, 'testnet', 'public');
    await assert.rejects(signerOn().signTransaction(xdr, Networks.PUBLIC), wrong);
    await assert.rejects(signerOn().signAuthEntry(entry, 1_100, Networks.PUBLIC), wrong);
  });

  it('comes from PULS3_NETWORK, and the code wins over it', () => {
    const secret = { PULS3_SECRET_KEY: Keypair.random().secret() };
    assert.equal(keypairSignerFromEnvironment(secret)?.network, undefined);
    assert.equal(keypairSignerFromEnvironment({ ...secret, PULS3_NETWORK: ' ' })?.network, undefined);
    assert.equal(keypairSignerFromEnvironment({ ...secret, PULS3_NETWORK: 'public' })?.network, 'public');
    const fromCode = keypairSignerFromEnvironment({ ...secret, PULS3_NETWORK: 'public' }, { network: 'testnet' });
    assert.equal(fromCode?.network, 'testnet');
    assert.throws(
      () => keypairSignerFromEnvironment({ ...secret, PULS3_NETWORK: 'mainnet' }),
      /PULS3_NETWORK must be testnet or public/,
    );
  });
});

describe('selecting the network', () => {
  const connect = (network?: Puls3Network) =>
    Puls3Sdk.connect('https://puls3.example/', network === undefined ? {} : { network });

  it('testnet, by name or by default', () => {
    assert.ok(connect());
    assert.ok(connect(TESTNET));
  });

  it('mainnet is refused while it has no addresses', () => {
    assert.throws(
      () => connect(MAINNET),
      (error: unknown) =>
        error instanceof NetworkUnavailable && /not deployed on the Stellar public/.test(error.message),
    );
    const { transport } = fakeTransport(() => null);
    assert.throws(() => new Puls3Sdk(transport, { hasSession: false, network: MAINNET }), NetworkUnavailable);
  });

  it('mainnet is accepted once every address and pin is set', () => {
    assert.ok(connect(mainnet));
  });

  it('a public network that breaks a limit is refused', () => {
    assert.throws(() => connect({ ...mainnet, maxFeeBps: 301 }), TypeError);
  });
});

describe('the mainnet limits (ADR-0017 D3)', () => {
  const refusedOverrides: Record<string, Partial<Puls3Network>> = {
    'no registrationOrigin': { registrationOrigin: null },
    'no serverSigningKey': { serverSigningKey: null },
    'no homeDomain': { homeDomain: null },
    'no webAuthDomain': { webAuthDomain: null },
    'a higher maxFeeStroops': { maxFeeStroops: 50_000_001 },
    'a higher maxTimeHorizonSeconds': { maxTimeHorizonSeconds: 901 },
    'a higher maxAuthLedgers': { maxAuthLedgers: 361 },
    'a maxFeeBps above the 3% of ADR-0019': { maxFeeBps: 301 },
    'an http RPC': { rpcUrl: 'http://rpc.example' },
    'the testnet RPC': { rpcUrl: TESTNET.rpcUrl },
    'the testnet escrow': { escrow: TESTNET.escrow },
    'the testnet USDC': { usdc: TESTNET.usdc },
  };
  for (const [what, override] of Object.entries(refusedOverrides)) {
    it(`refuses ${what}, whatever the base`, () => {
      const values = { ...publicValues, ...override };
      assert.throws(() => withNetwork(values, MAINNET), TypeError);
      assert.throws(() => withNetwork(override, mainnet), TypeError);
      assert.throws(() => withNetwork({ ...values, passphrase: Networks.PUBLIC }, TESTNET), TypeError);
      assert.throws(() => withNetwork({ ...values, passphrase: Networks.PUBLIC }, sandbox), TypeError);
    });
  }

  it('accepts a lower limit, another https RPC and other contracts', () => {
    const own = withNetwork({ maxFeeStroops: 1, rpcUrl: 'https://own.example', escrow: otherContract }, mainnet);
    assert.equal(own.escrow, otherContract);
  });

  it('do not change testnet', () => {
    assert.equal(withNetwork({ maxFeeStroops: 60_000_000, serverSigningKey: null }).maxFeeStroops, 60_000_000);
  });
});
