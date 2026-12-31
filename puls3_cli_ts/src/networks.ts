/**
 * The two networks of the CLI (#620). Testnet is the default; mainnet is used
 * only with `--network mainnet`. Each one has its own server, sessions, keys,
 * drafts, agents and hires.
 */
import { MAINNET, TESTNET, normalizeApiUrl, type Puls3Network } from '@puls3_org/sdk';

export const networkNames = ['testnet', 'mainnet'] as const;
export type NetworkName = (typeof networkNames)[number];

export interface CliNetwork {
  readonly name: NetworkName;
  /** What the SDK signs for on this network. */
  readonly sdk: Puls3Network;
  /** The network as the SDK names it for a key (ADR-0017 D1). */
  readonly keyNetwork: 'testnet' | 'public';
  /** The server used when neither `--api` nor `PULS3_API_URL` is set, or null when puls3 has none. */
  readonly apiUrl: string | null;
  /** The variable that seeds a session of this network (a secret). */
  readonly refreshTokenVariable: string;
  /** Where `whoami` reads the XLM balance. */
  readonly horizon: string;
}

/** The public testnet server. */
export const testnetApiUrl = 'https://puls3-testnet.api.serverpod.space/';

/** The networks the CLI knows. Mainnet has no server, and no contracts in the SDK, yet (#568, #569). */
export const cliNetworks: Readonly<Record<NetworkName, CliNetwork>> = Object.freeze({
  testnet: Object.freeze({
    name: 'testnet',
    sdk: TESTNET,
    keyNetwork: 'testnet',
    apiUrl: testnetApiUrl,
    refreshTokenVariable: 'PULS3_REFRESH_TOKEN',
    horizon: 'https://horizon-testnet.stellar.org/',
  }),
  mainnet: Object.freeze({
    name: 'mainnet',
    sdk: MAINNET,
    keyNetwork: 'public',
    apiUrl: null,
    refreshTokenVariable: 'PULS3_MAINNET_REFRESH_TOKEN',
    horizon: 'https://horizon.stellar.org/',
  }),
});

/** Whether puls3 has its contracts on [network]. */
export function isDeployed(network: CliNetwork): boolean {
  const { escrow, identityRegistry, reputationRegistry, usdc } = network.sdk;
  return [escrow, identityRegistry, reputationRegistry, usdc].every((contract) => contract !== '');
}

/** What a server answered when asked for its network. */
export type ServerNetwork =
  | { kind: 'stated'; passphrase: string }
  /** The server is older than `BackendHealth.networkPassphrase`. */
  | { kind: 'unstated' }
  | { kind: 'unreachable'; reason: string };

/** As long as one SDK call may take. */
const healthTimeoutMs = 20_000;

/** Whether [apiUrl] is a server URL: absolute http(s), with no query or fragment. */
export function isServerUrl(apiUrl: string): boolean {
  try {
    normalizeApiUrl(apiUrl);
    return true;
  } catch {
    return false;
  }
}

/** Asks the server at [apiUrl] for its network. The request carries no session, key or input. */
export async function askServerNetwork(apiUrl: string, fetcher: typeof fetch): Promise<ServerNetwork> {
  try {
    const response = await fetcher(`${normalizeApiUrl(apiUrl)}health/check`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: '{}',
      signal: AbortSignal.timeout(healthTimeoutMs),
    });
    if (!response.ok) return { kind: 'unreachable', reason: `health/check answered HTTP ${response.status}` };
    const body: unknown = await response.json();
    if (typeof body !== 'object' || body === null) {
      return { kind: 'unreachable', reason: 'health/check did not answer with an object' };
    }
    const passphrase = (body as { networkPassphrase?: unknown }).networkPassphrase;
    if (passphrase === undefined || passphrase === null) return { kind: 'unstated' };
    // Anything else is a statement this version cannot read, never "none".
    return { kind: 'stated', passphrase: typeof passphrase === 'string' ? passphrase : '' };
  } catch (e) {
    return { kind: 'unreachable', reason: e instanceof Error ? e.message : String(e) };
  }
}

/**
 * Why a server that answered [answer] cannot be used on [network], or null
 * when it can. A server that states no network is accepted on testnet only.
 */
export function serverNetworkProblem(
  answer: Exclude<ServerNetwork, { kind: 'unreachable' }>,
  network: CliNetwork,
): string | null {
  if (answer.kind === 'unstated') {
    return network.name === 'testnet' ? null : 'does not state its network';
  }
  if (answer.passphrase === network.sdk.passphrase) return null;
  const other = Object.values(cliNetworks).find((n) => n.sdk.passphrase === answer.passphrase);
  return `is on ${other?.name ?? 'another network'}`;
}
