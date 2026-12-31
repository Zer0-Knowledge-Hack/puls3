/**
 * One session file per network and server (#620). The public testnet server
 * keeps the file the CLI always used, so an existing session counts as a
 * testnet session. Every other pair gets a file of its own beside it.
 */
import { readdir, readFile } from 'node:fs/promises';
import { basename, dirname, join } from 'node:path';

import { defaultSessionFile, normalizeApiUrl, refreshTokenVariable, sessionFileVariable } from '@puls3_org/sdk';

import { cliNetworks, testnetApiUrl, type NetworkName } from './networks.js';

/** Thrown when the copied session was already used on another network or server. */
export class SessionOfAnotherNetwork extends Error {
  override readonly name = 'SessionOfAnotherNetwork';
}

/** The file for [network] and [apiUrl], given the one of the public testnet server. */
export function sessionFileFor(base: string, network: NetworkName, apiUrl: string): string {
  const server = `${normalizeApiUrl(apiUrl)}`;
  if (network === 'testnet' && server === `${normalizeApiUrl(testnetApiUrl)}`) return base;
  // encodeURIComponent keeps two servers apart; `%` is valid in a file name everywhere.
  const slug = encodeURIComponent(server.replace(/\/$/, '')).replace(/\*/g, '%2A');
  return `${base.replace(/\.json$/i, '')}-${network}-${slug}.json`;
}

/**
 * Throws [SessionOfAnotherNetwork] when [seed] (the copied token) already
 * started the session of another file beside [base]. Sending it to a second
 * server would hand over a session of the first one.
 */
export async function checkSeedIsNew(base: string, file: string, seed: string | undefined): Promise<void> {
  const token = seed?.trim() ?? '';
  if (token === '') return;
  const directory = dirname(base);
  const stem = basename(base).replace(/\.json$/i, '');
  let names: string[];
  try {
    names = await readdir(directory);
  } catch (e) {
    if ((e as { code?: unknown }).code === 'ENOENT') return;
    throw e;
  }
  for (const name of names) {
    const isSession = name === basename(base) || (name.startsWith(`${stem}-`) && name.endsWith('.json'));
    if (!isSession || name === basename(file)) continue;
    if ((await seedOf(join(directory, name))) === token) {
      throw new SessionOfAnotherNetwork('this session was already used on another network or server');
    }
  }
}

/**
 * [environment] with the session file of [network] and [apiUrl] and the token
 * copied for [network], for `CliSession.open`, which reads the token from
 * `PULS3_REFRESH_TOKEN`. That variable is for testnet only; mainnet has its own. Null when no session file can be placed. Throws
 * [SessionOfAnotherNetwork] before anything is sent.
 */
export async function sessionEnvironment(
  environment: Readonly<Record<string, string | undefined>>,
  network: NetworkName,
  apiUrl: string,
): Promise<Record<string, string | undefined> | null> {
  const base = defaultSessionFile(environment);
  if (base === null) return null;
  const file = sessionFileFor(base, network, apiUrl);
  const seed = environment[cliNetworks[network].refreshTokenVariable];
  await checkSeedIsNew(base, file, seed);
  return { ...environment, [refreshTokenVariable]: seed, [sessionFileVariable]: file };
}

async function seedOf(file: string): Promise<string | null> {
  try {
    const saved = JSON.parse(await readFile(file, 'utf8')) as { seed?: unknown } | null;
    return typeof saved?.seed === 'string' ? saved.seed : null;
  } catch (e) {
    // Removed meanwhile, or not a session: it cannot be this one. A file that
    // cannot be read could be, so that error is not hidden.
    if (e instanceof SyntaxError || (e as { code?: unknown }).code === 'ENOENT') return null;
    throw e;
  }
}
