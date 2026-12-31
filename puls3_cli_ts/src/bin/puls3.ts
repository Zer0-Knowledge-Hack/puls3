#!/usr/bin/env node
/**
 * `puls3`. Hire and Studio commands use the CLI session that `CliSession.open`
 * reads from the environment: `PULS3_REFRESH_TOKEN` seeds it once, and the
 * rotated tokens stay in the session file. Without either, only the catalog
 * works. `studio deploy`, and any Studio command with `--key`, signs in with
 * the key instead (a saved one, or `PULS3_SECRET_KEY` for deploy).
 */
import { createInterface } from 'node:readline/promises';

import { CliSession, Puls3Sdk, defaultSessionFile, keypairSigner } from '@puls3_org/sdk';

import { refreshTokenVariable, runPuls3, sessionFileVariable } from '../cli.js';
import { checkSeedIsNew, sessionFileFor } from '../session_file.js';

// The session file is the SDK's own (`$PULS3_NODE_SESSION_FILE`, else
// `node-session.json`), never the Dart MCP server's `PULS3_SESSION_FILE`: the
// two lock their files in ways that cannot see each other.
const environment: Record<string, string | undefined> = { ...process.env };

/** The question goes to stderr, so stdout keeps only the result. Only `y` or `yes` accepts. */
async function confirm(question: string): Promise<boolean> {
  const terminal = createInterface({ input: process.stdin, output: process.stderr });
  // Ctrl+D closes the input without an answer: that is a no.
  const closed = new Promise<string>((resolve) => terminal.once('close', () => resolve('')));
  try {
    return /^y(es)?$/i.test((await Promise.race([terminal.question(question), closed])).trim());
  } finally {
    terminal.close();
  }
}

const code = await runPuls3(process.argv.slice(2), {
  connect: async (apiUrl, { network, signer }) => {
    if (signer !== undefined) return Puls3Sdk.connect(apiUrl, { signer, network: network.sdk });
    const base = defaultSessionFile(environment);
    let session: CliSession | null = null;
    if (base !== null) {
      const file = sessionFileFor(base, network.name, apiUrl);
      await checkSeedIsNew(base, file, environment[refreshTokenVariable]);
      session = await CliSession.open(apiUrl, { environment: { ...environment, [sessionFileVariable]: file } });
    }
    return Puls3Sdk.connect(apiUrl, session === null ? { network: network.sdk } : { session, network: network.sdk });
  },
  signerOf: (secretKey, network) => keypairSigner(secretKey, { network }),
  environment,
  out: (text) => process.stdout.write(text),
  err: (text) => process.stderr.write(text),
  ...(process.stdin.isTTY && process.stderr.isTTY ? { confirm } : {}),
});
process.exitCode = code;
