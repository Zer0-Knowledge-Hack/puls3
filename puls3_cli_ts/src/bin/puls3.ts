#!/usr/bin/env node
/**
 * `puls3`. Hire and Studio commands use the CLI session that `CliSession.open`
 * reads from the environment: `PULS3_REFRESH_TOKEN` seeds it once, and the
 * rotated tokens stay in the session file. Without either, only the catalog
 * works. `studio deploy`, and any Studio command with `--key`, signs in with
 * the key instead (a saved one, or `PULS3_SECRET_KEY` for deploy).
 */
import { CliSession, Puls3Sdk, keypairSigner } from '@puls3_org/sdk';

import { runPuls3 } from '../cli.js';

// The session file is the SDK's own (`$PULS3_NODE_SESSION_FILE`, else
// `node-session.json`), never the Dart MCP server's `PULS3_SESSION_FILE`: the
// two lock their files in ways that cannot see each other.
const environment: Record<string, string | undefined> = { ...process.env };

const code = await runPuls3(process.argv.slice(2), {
  connect: async (apiUrl, { signer }) => {
    if (signer !== undefined) return Puls3Sdk.connect(apiUrl, { signer });
    const session = await CliSession.open(apiUrl, { environment });
    return Puls3Sdk.connect(apiUrl, session === null ? {} : { session });
  },
  signerOf: keypairSigner,
  environment,
  out: (text) => process.stdout.write(text),
  err: (text) => process.stderr.write(text),
});
process.exitCode = code;
