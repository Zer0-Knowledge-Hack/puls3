import { Networks } from '@stellar/stellar-base';

import { KeyNetworkMismatch } from './errors.js';

/**
 * The network a key belongs to (ADR-0017 D1). `public` is mainnet. A key for
 * a local sandbox names that network's own passphrase.
 */
export type Puls3KeyNetwork = 'testnet' | 'public' | { readonly kind: 'custom'; readonly passphrase: string };

/** What the network guard reads from a signer; never a secret. */
export interface SigningKey {
  publicKey(): string;
  /** The key's network. Without one the key is a testnet key. */
  readonly network?: Puls3KeyNetwork | undefined;
}

/**
 * Throws [KeyNetworkMismatch] unless [key] belongs to the network of
 * [passphrase] (ADR-0017 D2). A key with no network is a testnet key: it
 * keeps signing on testnet and is refused everywhere else. A passphrase or a
 * key network this version does not know never counts as testnet or public.
 */
export function checkKeyNetwork(key: SigningKey, passphrase: string): void {
  const owned = passphraseOf(key.network);
  if (owned === null || owned !== passphrase) {
    throw new KeyNetworkMismatch(owned === null ? 'an unknown network' : networkLabel(owned), networkLabel(passphrase));
  }
}

/** The passphrase of [network], or null for a value that is not a network. */
export function passphraseOf(network: Puls3KeyNetwork | undefined): string | null {
  if (network === undefined || network === 'testnet') return Networks.TESTNET;
  if (network === 'public') return Networks.PUBLIC;
  // Plain JavaScript can pass anything here.
  const custom = network as { kind?: unknown; passphrase?: unknown } | null;
  if (typeof custom !== 'object' || custom === null || custom.kind !== 'custom') return null;
  return typeof custom.passphrase === 'string' && custom.passphrase !== '' ? custom.passphrase : null;
}

function networkLabel(passphrase: string): string {
  if (passphrase === Networks.TESTNET) return 'testnet';
  if (passphrase === Networks.PUBLIC) return 'public';
  return passphrase;
}
