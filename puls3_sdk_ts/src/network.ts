import { Networks, StrKey } from '@stellar/stellar-base';

import { NetworkUnavailable } from './errors.js';

/**
 * The chain the SDK signs for, and the contracts it accepts to sign calls to
 * (ADR-0010 D3). These come from the SDK, never from the server's answer: a
 * server that asks for a call to another contract is refused.
 */
export interface Puls3Network {
  /** The network passphrase every signature covers. */
  readonly passphrase: string;
  /** The ERC-8183 escrow: `create_job`, `fund`, `complete`, `reject`. */
  readonly escrow: string;
  /** The Identity Registry: `register_full`, `set_agent_wallet`. */
  readonly identityRegistry: string;
  /** The Reputation Registry: `give_feedback`. */
  readonly reputationRegistry: string;
  /** The USDC Stellar Asset Contract, the only token `fund` may move. */
  readonly usdc: string;
  /** The highest total fee, in stroops, the SDK signs. */
  readonly maxFeeStroops: number;
  /**
   * The highest platform fee, in basis points, a `fund` may accept: its
   * `max_fee_bps` argument (D3 rule 4). The server sends
   * `PULS3_PLATFORM_FEE_BPS`; the escrow caps it at 1000 (`MAX_FEE_BPS`).
   */
  readonly maxFeeBps: number;
  /**
   * The origin of the agent registration files (`<origin>/registry/<hex>`),
   * the server's web origin or `PULS3_REGISTRATION_BASE_URL`. When set, a
   * `register_full` URI must be on it. Null accepts any origin.
   */
  readonly registrationOrigin: string | null;
  /**
   * The server's SEP-10 signing key (`G…`). When set, a login challenge must
   * come from it and carry its signature. The app reads the same value from
   * `PULS3_AUTH_SERVER_SIGNING_KEY`.
   */
  readonly serverSigningKey: string | null;
  /** The SEP-10 home domain. When set, the challenge must name it. */
  readonly homeDomain: string | null;
  /**
   * The SEP-10 `web_auth_domain`: the host that serves the challenge. When
   * set, the challenge's `web_auth_domain` operation must carry it.
   */
  readonly webAuthDomain: string | null;
  /**
   * The Soroban RPC the SDK reads the chain from itself, for what it must
   * not take from the puls3 server: an agent's registered wallet and the
   * latest ledger (ADR-0010 D3 rules 4 and 8).
   */
  readonly rpcUrl: string;
  /**
   * How far ahead, in seconds, a transaction's `maxTime` may be (D3 rule 6).
   * A preparation the server made long ago, or one valid for years, is
   * refused. The server prepares for 10 minutes.
   */
  readonly maxTimeHorizonSeconds: number;
  /**
   * How many ledgers past the latest one an authorization entry may stay
   * valid (D3 rule 8). The server asks for about 180 (its 10-minute window
   * plus a margin); 360 is about 30 minutes.
   */
  readonly maxAuthLedgers: number;
}

/**
 * puls3 on Stellar testnet, from `contracts/deployments/testnet.json` and
 * `docs/verification/live-hire.md`. A new escrow (the 0.3.0 rotation) needs
 * a new release of this package, or an override in [withNetwork].
 */
export const TESTNET: Puls3Network = Object.freeze({
  passphrase: Networks.TESTNET,
  escrow: 'CBRD7A7MXINM7LREKCL3RMKRQ5UMLGKNHAEYY4JT7MVBBB7R5QV4TPE2',
  identityRegistry: 'CD5QZOKGRBV35C5SDT6PG7S72XGG4BHQAC2L56YLNBJDUL4LDMTXFIJJ',
  reputationRegistry: 'CBJZYEJ5DS7TDLA2ECRAW3ICQIYAOMTCQ5QSY7PYJ5PJ2W5EAHPBP5Q4',
  usdc: 'CBIELTK6YBZJU5UP2WWQEUCYKLPU6AUNZ2BQ4WWFEIE3USCIHMXQDAMA',
  maxFeeStroops: 50_000_000,
  // Production runs with `PULS3_PLATFORM_FEE_BPS=0` (puls3_server/README.md,
  // "First deploy"). The cap also accepts the 3% fee of ADR-0019, so that it
  // can be rehearsed here before mainnet (#592). Agents are registered under
  // the server's web origin (docs/verification/live-hire.md).
  maxFeeBps: 300,
  registrationOrigin: 'https://puls3-hub-on-stellar.serverpod.space',
  // The public `G…` of the server's `walletAuthSigningKey` and its SEP-10
  // domains, as the web app pins them (#176, `39508a41`).
  serverSigningKey: 'GBEELNIKCJBWCVR4KYEP4LTLXWGD5MOSLRF32CHFULLMPGNTKBBKHOEG',
  homeDomain: 'puls3-hub-on-stellar.api.serverpod.space',
  webAuthDomain: 'puls3-hub-on-stellar.api.serverpod.space',
  rpcUrl: 'https://soroban-testnet.stellar.org',
  maxTimeHorizonSeconds: 900,
  maxAuthLedgers: 360,
});

/**
 * puls3 on the Stellar public network, with the limits of ADR-0017 D3. The
 * SDK never picks it by itself: pass it as `network`.
 *
 * puls3 is not deployed there yet, so the contracts, the server's pins and
 * the RPC are empty and the SDK refuses to connect with it
 * ([NetworkUnavailable]). They come from `contracts/deployments/mainnet.json`
 * once it exists; a test fails until they do.
 */
export const MAINNET: Puls3Network = Object.freeze({
  passphrase: Networks.PUBLIC,
  escrow: '',
  identityRegistry: '',
  reputationRegistry: '',
  usdc: '',
  maxFeeStroops: 50_000_000,
  // The mainnet `fee_bps` (ADR-0019).
  maxFeeBps: 300,
  registrationOrigin: '',
  serverSigningKey: '',
  homeDomain: '',
  webAuthDomain: '',
  rpcUrl: '',
  maxTimeHorizonSeconds: 900,
  maxAuthLedgers: 360,
});

const contractKeys = ['escrow', 'identityRegistry', 'reputationRegistry', 'usdc'] as const;

/**
 * Why [network] may not sign on the public network, or null when it may or
 * is another network. The limits hold for any object with the public
 * passphrase, whatever it was built from (ADR-0017 D3).
 */
export function publicNetworkProblem(network: Puls3Network): string | null {
  if (network.passphrase !== Networks.PUBLIC) return null;
  for (const key of contractKeys) {
    if (!StrKey.isValidContract(network[key])) return `${key} is not a contract address`;
    // Left over from [TESTNET] as the base: no such contract on mainnet.
    if (network[key] === TESTNET[key]) return `${key} is the testnet contract, not one on the public network`;
  }
  for (const key of ['registrationOrigin', 'serverSigningKey', 'homeDomain', 'webAuthDomain'] as const) {
    if (typeof network[key] !== 'string' || network[key] === '') return `${key} must be set on the public network`;
  }
  if (!StrKey.isValidEd25519PublicKey(network.serverSigningKey!)) return 'serverSigningKey is not a G… address';
  for (const key of ['maxFeeStroops', 'maxTimeHorizonSeconds', 'maxAuthLedgers', 'maxFeeBps'] as const) {
    if (!Number.isSafeInteger(network[key]) || network[key] < 0 || network[key] > MAINNET[key]) {
      return `${key} must be at most ${MAINNET[key]} on the public network`;
    }
  }
  if (network.rpcUrl === TESTNET.rpcUrl) return 'rpcUrl is the testnet RPC, not one of the public network';
  if (!URL.canParse(network.rpcUrl) || new URL(network.rpcUrl).protocol !== 'https:') {
    return 'rpcUrl must be an https URL on the public network';
  }
  return null;
}

/**
 * [network], when the SDK can work on it. Throws [NetworkUnavailable] for
 * [MAINNET] while puls3 has no contracts there, and a `TypeError` for a
 * public network that breaks a limit.
 */
export function requireAvailable(network: Puls3Network): Puls3Network {
  if (network.passphrase === Networks.PUBLIC && contractKeys.every((key) => network[key] === '')) {
    throw new NetworkUnavailable('puls3 is not deployed on the Stellar public network yet. Use TESTNET.');
  }
  const problem = publicNetworkProblem(network);
  if (problem !== null) throw new TypeError(problem);
  return network;
}

/**
 * [base] with some values replaced, for example the contracts of a local
 * sandbox or the server's signing key. On the public network it refuses to
 * drop a pin, to raise a limit above [MAINNET]'s, to keep a testnet contract
 * and an RPC that is not `https` (ADR-0017 D3).
 *
 * Overriding the RPC or a contract means trusting it: the SDK reads the
 * agent's wallet and the jobs through them, so a wrong one can redirect a
 * payment.
 */
export function withNetwork(overrides: Partial<Puls3Network>, base: Puls3Network = TESTNET): Puls3Network {
  const network = { ...base, ...overrides };
  const problem = publicNetworkProblem(network);
  if (problem !== null) throw new TypeError(problem);
  for (const key of contractKeys) {
    if (!StrKey.isValidContract(network[key])) {
      throw new TypeError(`${key} is not a contract address`);
    }
  }
  if (network.serverSigningKey !== null && !StrKey.isValidEd25519PublicKey(network.serverSigningKey)) {
    throw new TypeError('serverSigningKey is not a G… address');
  }
  for (const key of ['maxFeeStroops', 'maxTimeHorizonSeconds', 'maxAuthLedgers'] as const) {
    if (!Number.isSafeInteger(network[key]) || network[key] <= 0) {
      throw new TypeError(`${key} must be a positive integer`);
    }
  }
  // The escrow refuses a fee above `MAX_FEE_BPS` (1000) in any case.
  if (!Number.isSafeInteger(network.maxFeeBps) || network.maxFeeBps < 0 || network.maxFeeBps > 1_000) {
    throw new TypeError('maxFeeBps must be an integer from 0 to 1000');
  }
  if (network.registrationOrigin !== null) {
    let origin: URL;
    try {
      origin = new URL(network.registrationOrigin);
    } catch {
      throw new TypeError('registrationOrigin is not a URL');
    }
    if (origin.origin !== network.registrationOrigin) {
      throw new TypeError('registrationOrigin must be an origin, such as https://example.com, with no path');
    }
  }
  let rpc: URL;
  try {
    rpc = new URL(network.rpcUrl);
  } catch {
    throw new TypeError('rpcUrl is not a URL');
  }
  if (rpc.protocol !== 'https:' && rpc.protocol !== 'http:') {
    throw new TypeError('rpcUrl must be an http or https URL');
  }
  return Object.freeze(network);
}
