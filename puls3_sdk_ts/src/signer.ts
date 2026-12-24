import { inspect } from 'node:util';

import { Keypair, StrKey, TransactionBuilder, authorizeEntry, xdr } from '@stellar/stellar-base';

import { checkKeyNetwork, passphraseOf, type Puls3KeyNetwork } from './key_network.js';

/**
 * Signs for one Stellar account (ADR-0010 D2). The SDK asks it to sign only
 * what passed the checks of D3, and never sends the secret anywhere.
 *
 * [keypairSigner] holds a secret in this process. A program can bring its
 * own implementation (a KMS, a hardware key) so the SDK never sees one.
 */
export interface Puls3Signer {
  /**
   * The network the key belongs to (ADR-0017). The SDK refuses to use it on
   * any other one. Left out, the key is a testnet key.
   */
  readonly network?: Puls3KeyNetwork;
  /** The account's `G…` address. */
  publicKey(): string;
  /** Signs a base64 transaction envelope and returns it signed. */
  signTransaction(envelopeXdr: string, networkPassphrase: string): Promise<string>;
  /**
   * Signs a base64 `SorobanAuthorizationEntry` with address credentials,
   * valid until [validUntilLedger], and returns it signed.
   */
  signAuthEntry(entryXdr: string, validUntilLedger: number, networkPassphrase: string): Promise<string>;
}

/** The environment variable [keypairSignerFromEnvironment] reads. */
export const secretKeyVariable = 'PULS3_SECRET_KEY';

/** The environment variable that names that key's network: `testnet` or `public`. */
export const networkVariable = 'PULS3_NETWORK';

export interface KeypairSignerOptions {
  /** The network the key was made for. Left out, it is a testnet key. */
  network?: Puls3KeyNetwork;
}

/**
 * A signer over an `S…` secret. Use a key made for the SDK, not the wallet
 * you use in the app. It signs only on [KeypairSignerOptions.network], and on
 * testnet when that is left out.
 *
 * The secret stays inside the returned object: it is not a property, so
 * `JSON.stringify`, `util.inspect` and a thrown error never show it.
 */
export function keypairSigner(secret: string, options: KeypairSignerOptions = {}): Puls3Signer {
  if (typeof secret !== 'string' || !StrKey.isValidEd25519SecretSeed(secret.trim())) {
    // Never echo the value: it may be a real secret with a typo.
    throw new TypeError('The secret key is not a valid S… key');
  }
  const network = options.network;
  if (passphraseOf(network) === null) {
    throw new TypeError("network must be 'testnet', 'public' or { kind: 'custom', passphrase }");
  }
  const keypair = Keypair.fromSecret(secret.trim());
  const address = keypair.publicKey();
  const signer: Puls3Signer = {
    ...(network === undefined
      ? {}
      : { network: typeof network === 'string' ? network : Object.freeze({ ...network }) }),
    publicKey: () => address,
    async signTransaction(envelopeXdr, networkPassphrase) {
      checkKeyNetwork(signer, networkPassphrase);
      const tx = TransactionBuilder.fromXDR(envelopeXdr, networkPassphrase);
      tx.sign(keypair);
      return tx.toXDR();
    },
    async signAuthEntry(entryXdr, validUntilLedger, networkPassphrase) {
      checkKeyNetwork(signer, networkPassphrase);
      const entry = xdr.SorobanAuthorizationEntry.fromXDR(entryXdr, 'base64');
      const signed = await authorizeEntry(entry, keypair, validUntilLedger, networkPassphrase);
      return signed.toXDR('base64');
    },
  };
  Object.defineProperties(signer, {
    toJSON: { value: () => ({ publicKey: address }) },
    toString: { value: () => `Puls3Signer(${address})` },
    [inspect.custom]: { value: () => `Puls3Signer(${address})` },
  });
  return Object.freeze(signer);
}

/**
 * [keypairSigner] over the secret in `PULS3_SECRET_KEY`, or null when it is
 * not set. The secret is read from the environment, never an argument on a
 * command line. Its network is [options.network], else `PULS3_NETWORK`, else
 * testnet; a `PULS3_NETWORK` that is not `testnet` or `public` is refused.
 */
export function keypairSignerFromEnvironment(
  environment: Readonly<Record<string, string | undefined>> = process.env,
  options: KeypairSignerOptions = {},
): Puls3Signer | null {
  const secret = environment[secretKeyVariable]?.trim();
  if (secret === undefined || secret === '') return null;
  const network = options.network ?? environmentNetwork(environment);
  return keypairSigner(secret, network === undefined ? {} : { network });
}

function environmentNetwork(
  environment: Readonly<Record<string, string | undefined>>,
): 'testnet' | 'public' | undefined {
  const value = environment[networkVariable]?.trim();
  if (value === undefined || value === '') return undefined;
  // Never echo the value: a secret may have been pasted there by mistake.
  if (value !== 'testnet' && value !== 'public') throw new TypeError(`${networkVariable} must be testnet or public`);
  return value;
}
