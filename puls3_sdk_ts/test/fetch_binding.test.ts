import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import { Address, Keypair, xdr } from '@stellar/stellar-base';

import { SorobanRpcReader } from '../src/chain_reader.js';
import { Puls3NetworkError, Puls3ProtocolError } from '../src/errors.js';
import { TESTNET } from '../src/network.js';
import { Puls3Sdk } from '../src/sdk.js';
import { keypairSigner } from '../src/signer.js';
import { HttpTransport } from '../src/transport.js';
import { fakeTransport, hireDetailJson, hireJson, preparedJson } from './support.js';

const api = 'https://puls3.example/';

/**
 * A `fetch` that, like the one of Cloudflare Workers, throws "Illegal
 * invocation" when it is called with any `this` but `globalThis` (#625).
 * [answer] gives the body of each response; [urls] records what was fetched.
 */
function strictFetch(answer: () => string, urls: string[] = []): typeof fetch {
  return function (this: unknown, input: string | URL | Request, _init?: RequestInit) {
    if (this !== undefined && this !== globalThis) throw new TypeError('Illegal invocation');
    urls.push(String(input instanceof Request ? input.url : input));
    return Promise.resolve(new Response(answer(), { status: 200 }));
  } as typeof fetch;
}

/** Runs [body] with the global `fetch` replaced by [replacement]. */
async function withGlobalFetch(replacement: typeof fetch, body: () => Promise<void>): Promise<void> {
  const original = globalThis.fetch;
  globalThis.fetch = replacement;
  try {
    await body();
  } finally {
    globalThis.fetch = original;
  }
}

const wallet = Keypair.random().publicKey();
const simulatedWallet = () =>
  JSON.stringify({
    jsonrpc: '2.0',
    id: 1,
    result: { results: [{ xdr: (new Address(wallet).toScVal() as xdr.ScVal).toXDR('base64') }] },
  });

describe('fetch is never called as a method (#625)', () => {
  it('HttpTransport calls a fetch passed in options as a plain function', async () => {
    const urls: string[] = [];
    const transport = new HttpTransport(api, { fetch: strictFetch(() => '', urls) });

    assert.equal(await transport.call('agent', 'list', {}), null);
    assert.deepEqual(urls, [`${api}agent/list`]);
  });

  it('HttpTransport calls the global fetch with globalThis as this', async () => {
    const urls: string[] = [];
    await withGlobalFetch(
      strictFetch(() => '', urls),
      async () => {
        assert.equal(await new HttpTransport(api).call('agent', 'list', {}), null);
      },
    );
    assert.equal(urls.length, 1);
  });

  it('SorobanRpcReader calls a fetch it is given as a plain function', async () => {
    const reader = new SorobanRpcReader(TESTNET, Keypair.random().publicKey(), strictFetch(simulatedWallet));

    assert.equal(await reader.agentWallet(39), wallet);
  });

  it('SorobanRpcReader calls the global fetch with globalThis as this', async () => {
    await withGlobalFetch(strictFetch(simulatedWallet), async () => {
      const reader = new SorobanRpcReader(TESTNET, Keypair.random().publicKey());
      assert.equal(await reader.agentWallet(39), wallet);
    });
  });

  it("the SDK's default chain reader reads through the fetch option", async () => {
    const signer = keypairSigner(Keypair.random().secret());
    const { transport } = fakeTransport((call) => {
      switch (`${call.endpoint}.${call.method}`) {
        case 'hire.createHire':
          return { hire: { ...hireJson, consumer: signer.publicKey() }, preparedCreateJob: preparedJson('createJob') };
        case 'hire.getHire':
          return { ...hireDetailJson, hire: { ...hireJson, consumer: signer.publicKey(), status: null } };
        default:
          throw new Error(`unexpected call ${call.endpoint}.${call.method}`);
      }
    });
    const urls: string[] = [];
    // The RPC answers garbage, so hire stops at its first chain read: the
    // agent's wallet on the Identity Registry, before anything is signed.
    const sdk = new Puls3Sdk(transport, { hasSession: true, signer, fetch: strictFetch(() => '<html>', urls) });

    await withGlobalFetch(
      (() => Promise.reject(new Error('the global fetch must not be used'))) as unknown as typeof fetch,
      async () => {
        await assert.rejects(
          sdk.hire(30, 'Review this.', { maxPrice: 5_000_000 }),
          (e: unknown) => e instanceof Puls3ProtocolError,
        );
      },
    );
    assert.deepEqual(urls, [TESTNET.rpcUrl]);
  });

  it('Puls3Sdk.connect signs in through the fetch option, never the global one', async () => {
    const urls: string[] = [];
    let globalCalls = 0;
    const sdk = Puls3Sdk.connect(api, {
      signer: keypairSigner(Keypair.random().secret()),
      fetch: strictFetch(() => '<html>', urls),
    });
    await withGlobalFetch(
      (() => {
        globalCalls++;
        return Promise.reject(new Error('the global fetch must not be used'));
      }) as unknown as typeof fetch,
      async () => {
        // The SEP-10 challenge answers garbage, so the sign-in stops there.
        await assert.rejects(sdk.listMyHires(), (e: unknown) => e instanceof Puls3ProtocolError);
      },
    );
    assert.equal(globalCalls, 0);
    assert.ok(urls.length > 0 && urls.every((u) => u.startsWith(api)));
  });

  it("Puls3Sdk.connect sends hire's API calls and its chain read through the fetch option", async () => {
    const signer = keypairSigner(Keypair.random().secret());
    const hire = { ...hireJson, consumer: signer.publicKey() };
    const urls: string[] = [];
    // A plain function, not an arrow, so that it sees the `this` it is called
    // with and throws like workerd's fetch when called as a method.
    const option = function (this: unknown, input: string | URL | Request, _init?: RequestInit) {
      if (this !== undefined && this !== globalThis) throw new TypeError('Illegal invocation');
      const url = String(input instanceof Request ? input.url : input);
      urls.push(url);
      const body =
        url === `${api}hire/createHire`
          ? JSON.stringify({ hire, preparedCreateJob: preparedJson('createJob') })
          : url === `${api}hire/getHire`
            ? JSON.stringify({ ...hireDetailJson, hire: { ...hire, status: null } })
            : '<html>';
      return Promise.resolve(new Response(body, { status: 200 }));
    } as typeof fetch;
    let globalCalls = 0;
    const sdk = Puls3Sdk.connect(api, {
      signer,
      session: { authorization: async () => 'Bearer t', refresh: async () => 'skipped' },
      fetch: option,
    });

    await withGlobalFetch(
      (() => {
        globalCalls++;
        return Promise.reject(new Error('the global fetch must not be used'));
      }) as unknown as typeof fetch,
      async () => {
        await assert.rejects(
          sdk.hire(30, 'Review this.', { maxPrice: 5_000_000 }),
          (e: unknown) => e instanceof Puls3ProtocolError || e instanceof Puls3NetworkError,
        );
      },
    );
    assert.equal(globalCalls, 0);
    assert.deepEqual(urls, [`${api}hire/createHire`, `${api}hire/getHire`, TESTNET.rpcUrl]);
  });
});
