/**
 * Local keys (#468): a keypair created on the builder's machine, kept in
 * a file only they can read, so `studio deploy --key <name>` never needs a
 * secret pasted by hand. A key belongs to one network (#620).
 *
 * The secret is generated with `node:crypto` and encoded as a Stellar secret
 * seed (`S…`, StrKey). Its public key comes from the SDK's `keypairSigner`,
 * which also proves the seed is valid. No new dependency.
 */
import { randomBytes } from 'node:crypto';
import { chmod, mkdir, readdir, readFile, unlink, writeFile } from 'node:fs/promises';
import { homedir } from 'node:os';
import { join } from 'node:path';

import { networkNames, type NetworkName } from './networks.js';

/** A saved key. `secretKey` never reaches any output. */
export interface SavedKey {
  name: string;
  network: NetworkName;
  publicKey: string;
  secretKey: string;
  createdAt: string;
}

/** Where keys are kept, so tests can pass a fake. */
export interface KeyStore {
  /** The directory, as it is shown to the builder. */
  readonly location: string;
  read(name: string): Promise<SavedKey | null>;
  /** Writes a new key, owner-only; throws `KeyExists` when the name is taken. Returns the file path. */
  create(key: SavedKey): Promise<string>;
  list(): Promise<SavedKey[]>;
  /** Whether a key was removed. */
  remove(name: string): Promise<boolean>;
}

/** The variable that overrides the keys directory. */
export const keysDirVariable = 'PULS3_KEYS_DIR';

/** A key name: lowercase letters, digits and dashes, 1 to 32 characters. */
export function isKeyName(name: string): boolean {
  return /^[a-z0-9][a-z0-9-]{0,31}$/.test(name);
}

/** What a value meant as a secret key really is, so an error can say what was pasted. */
export function classifySecret(value: string): 'session' | 'publicKey' | 'secretKey' | 'other' {
  const v = value.trim();
  if (v.startsWith('sajrt:')) return 'session';
  if (/^G[A-Z2-7]{55}$/.test(v)) return 'publicKey';
  if (/^S[A-Z2-7]{55}$/.test(v)) return 'secretKey';
  return 'other';
}

/** `G…` shortened to its first and last four characters, as the docs and issues show it. */
export function shortAddress(address: string): string {
  return address.length > 12 ? `${address.slice(0, 4)}…${address.slice(-4)}` : address;
}

const base32 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

/** CRC16-XModem, the checksum of Stellar's StrKey. */
function crc16(bytes: Uint8Array): number {
  let crc = 0;
  for (const byte of bytes) {
    crc ^= byte << 8;
    for (let i = 0; i < 8; i++) crc = crc & 0x8000 ? ((crc << 1) ^ 0x1021) & 0xffff : (crc << 1) & 0xffff;
  }
  return crc;
}

function encodeBase32(bytes: Uint8Array): string {
  let bits = 0;
  let value = 0;
  let out = '';
  for (const byte of bytes) {
    value = (value << 8) | byte;
    bits += 8;
    while (bits >= 5) {
      out += base32[(value >>> (bits - 5)) & 31];
      bits -= 5;
    }
  }
  if (bits > 0) out += base32[(value << (5 - bits)) & 31];
  return out;
}

/** A Stellar secret seed (`S…`) for [seed], 32 bytes. */
export function encodeSecretSeed(seed: Uint8Array): string {
  if (seed.length !== 32) throw new RangeError('a seed is 32 bytes');
  const payload = new Uint8Array(33);
  payload[0] = 18 << 3; // version byte of a secret seed: 'S'
  payload.set(seed, 1);
  const crc = crc16(payload);
  const full = new Uint8Array(35);
  full.set(payload);
  full[33] = crc & 0xff; // little-endian
  full[34] = crc >> 8;
  return encodeBase32(full);
}

/** A new random secret seed. */
export function newSecretSeed(random: (size: number) => Uint8Array = (n) => new Uint8Array(randomBytes(n))): string {
  return encodeSecretSeed(random(32));
}

/** The default keys directory: `$PULS3_KEYS_DIR`, else the config directory of the CLI session. */
export function keysDirectory(
  environment: Readonly<Record<string, string | undefined>>,
  platform = process.platform,
): string {
  const set = (name: string) => {
    const value = environment[name]?.trim();
    return value === undefined || value === '' ? null : value;
  };
  const explicit = set(keysDirVariable);
  if (explicit !== null) return explicit;
  if (platform === 'win32') {
    const appData = set('APPDATA');
    if (appData !== null) return join(appData, 'puls3', 'keys');
  }
  const config = set('XDG_CONFIG_HOME');
  if (config !== null) return join(config, 'puls3', 'keys');
  return join(set('HOME') ?? homedir(), '.config', 'puls3', 'keys');
}

/** Thrown when a key name is already taken. */
export class KeyExists extends Error {
  override readonly name = 'KeyExists';
}

/**
 * Keys as one JSON file each in [directory]: the directory is created
 * owner-only (0700) and every file is written owner-only (0600) with an
 * exclusive create, so an existing key is never overwritten. On Windows the
 * modes are not enforced; the default directory is under the user's own
 * `%APPDATA%`.
 */
export function fileKeyStore(directory: string): KeyStore {
  const path = (name: string) => join(directory, `${name}.json`);
  const parse = (text: string): SavedKey | null => {
    try {
      const v = JSON.parse(text) as Partial<SavedKey>;
      if (typeof v.name !== 'string' || typeof v.publicKey !== 'string' || typeof v.secretKey !== 'string') return null;
      // A key saved before #620 is a testnet key. One of a network this
      // version does not know is not usable, and never counts as testnet.
      const network = networkNames.find((known) => known === (v.network ?? 'testnet'));
      if (network === undefined) return null;
      return {
        name: v.name,
        network,
        publicKey: v.publicKey,
        secretKey: v.secretKey,
        createdAt: typeof v.createdAt === 'string' ? v.createdAt : '',
      };
    } catch {
      return null;
    }
  };
  return {
    location: directory,
    async read(name) {
      try {
        return parse(await readFile(path(name), 'utf8'));
      } catch (e) {
        if ((e as { code?: unknown }).code === 'ENOENT') return null;
        throw e;
      }
    },
    async create(key) {
      await mkdir(directory, { recursive: true, mode: 0o700 });
      const file = path(key.name);
      try {
        await writeFile(file, `${JSON.stringify(key, null, 2)}\n`, { mode: 0o600, flag: 'wx' });
      } catch (e) {
        if ((e as { code?: unknown }).code === 'EEXIST') throw new KeyExists(`a key named ${key.name} already exists`);
        throw e;
      }
      await chmod(file, 0o600).catch(() => {});
      return file;
    },
    async list() {
      let names: string[];
      try {
        names = (await readdir(directory)).filter((f) => f.endsWith('.json')).map((f) => f.slice(0, -5));
      } catch (e) {
        if ((e as { code?: unknown }).code === 'ENOENT') return [];
        throw e;
      }
      const keys: SavedKey[] = [];
      for (const name of names.sort()) {
        const key = await this.read(name);
        if (key !== null) keys.push(key);
      }
      return keys;
    },
    async remove(name) {
      try {
        await unlink(path(name));
        return true;
      } catch (e) {
        if ((e as { code?: unknown }).code === 'ENOENT') return false;
        throw e;
      }
    },
  };
}

/** Funds accounts on testnet only. */
const friendbot = 'https://friendbot.stellar.org/';

/** Funds [publicKey] on testnet with Friendbot. Throws with a short reason on failure. */
export async function fundWithFriendbot(publicKey: string, fetcher: typeof fetch): Promise<void> {
  const response = await fetcher(`${friendbot}?addr=${encodeURIComponent(publicKey)}`);
  if (!response.ok) throw new Error(`Friendbot answered HTTP ${response.status}`);
}

/** The native XLM balance of [publicKey] on the network of [horizon], or null when the account does not exist yet. */
export async function xlmBalance(publicKey: string, horizon: string, fetcher: typeof fetch): Promise<string | null> {
  const response = await fetcher(`${horizon}accounts/${encodeURIComponent(publicKey)}`);
  if (response.status === 404) return null;
  if (!response.ok) throw new Error(`Horizon answered HTTP ${response.status}`);
  const body = (await response.json()) as { balances?: { asset_type?: string; balance?: string }[] };
  return body.balances?.find((b) => b.asset_type === 'native')?.balance ?? '0';
}
