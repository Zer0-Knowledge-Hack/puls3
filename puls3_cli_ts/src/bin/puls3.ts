#!/usr/bin/env node
/**
 * `puls3`. Hire and Studio commands use the CLI session that `CliSession.open`
 * reads from the environment: `PULS3_REFRESH_TOKEN` seeds it once, and the
 * rotated tokens stay in the session file. Without either, only the catalog
 * works. `studio deploy` signs in with `PULS3_SECRET_KEY` instead.
 */
import { CliSession, Puls3Sdk, keypairSigner } from '@puls3_org/sdk';

import { runPuls3, sessionFileVariable } from '../cli.js';

/** The SDK names the file variable for Node programs; the CLI keeps its documented name. */
const sdkSessionFileVariable = 'PULS3_NODE_SESSION_FILE';

const environment: Record<string, string | undefined> = { ...process.env };
const explicitFile = environment[sessionFileVariable]?.trim();
if (explicitFile !== undefined && explicitFile !== '') environment[sdkSessionFileVariable] = explicitFile;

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
