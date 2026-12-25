#!/usr/bin/env node
/**
 * `puls3-mcp`: the puls3 MCP server on stdin and stdout.
 *
 * `PULS3_NETWORK` names the Stellar network, `testnet` (the default) or
 * `mainnet`. On mainnet no session is read and only the catalog tools work;
 * while the SDK has no contracts there, the catalog is empty.
 *
 * The server URL comes from `PULS3_API_URL`, and `PULS3_APP_URL` (optional)
 * names its web app for the links of `hire_start`. The hire and Studio tools use the
 * wallet session that `CliSession.open` reads from the environment:
 * `PULS3_REFRESH_TOKEN` seeds it once, and the rotated tokens stay in the
 * SDK's session file (`PULS3_NODE_SESSION_FILE`, else `node-session.json`),
 * the file the TypeScript `puls3` CLI uses too. Without a session the server
 * still starts and the catalog tools work.
 *
 * stdout carries the protocol only, so every message for a person goes to
 * stderr. No token is ever written there.
 */
import { StdioServerTransport } from '@modelcontextprotocol/sdk/server/stdio.js';
import { CliSession, MAINNET, NetworkUnavailable, Puls3Sdk } from '@puls3_org/sdk';

import {
  appUrlVariable,
  createPuls3McpServer,
  emptyCatalogSdk,
  networkNames,
  networkVariable,
  parseNetwork,
  redactedTokens,
  redactedUrl,
  walletVariable,
  type McpSdk,
} from '../server.js';

const network = parseNetwork(process.env[networkVariable]);
if (network === null) {
  const given = redactedTokens(process.env[networkVariable] ?? '').trim();
  process.stderr.write(
    `error: Usage: ${networkVariable} must be one of ${networkNames.join(', ')} (or public for mainnet): ${given}\n`,
  );
  process.exit(64);
}

const apiText = (process.env['PULS3_API_URL'] ?? '').trim();
if (apiText === '') {
  process.stderr.write('error: Usage: set PULS3_API_URL to the puls3 server URL.\n');
  process.exit(64);
}
// A URL in a message for a person never carries user info (`https://user:token@host/`).
const shownUrl = redactedUrl(apiText);
if (!/^https?:\/\/[^/]/i.test(apiText)) {
  process.stderr.write(`error: Usage: PULS3_API_URL must be an absolute http or https URL: ${shownUrl}\n`);
  process.exit(64);
}

const appText = (process.env[appUrlVariable] ?? '').trim();
if (appText !== '' && !(/^https?:\/\/[^/]/i.test(appText) && URL.canParse(appText))) {
  process.stderr.write(
    `error: Usage: ${appUrlVariable} must be an absolute http or https URL: ${redactedUrl(appText)}\n`,
  );
  process.exit(64);
}

let session: CliSession | null = null;
if (network === 'testnet') {
  try {
    session = await CliSession.open(apiText, { environment: process.env });
  } catch (e) {
    // A session file that cannot be read must not take the catalog down.
    const message = e instanceof Error ? e.message : String(e);
    process.stderr.write(redactedTokens(`puls3-mcp: SessionFile: ${message}. Starting without a wallet session.\n`));
  }
}

let sdk: McpSdk;
try {
  sdk = Puls3Sdk.connect(apiText, {
    ...(session === null ? {} : { session }),
    ...(network === 'mainnet' ? { network: MAINNET } : {}),
  });
} catch (e) {
  if (e instanceof NetworkUnavailable) {
    sdk = emptyCatalogSdk();
  } else {
    process.stderr.write(`error: Usage: PULS3_API_URL must be an absolute http or https URL: ${shownUrl}\n`);
    process.exit(64);
  }
}

const server = createPuls3McpServer({
  sdk,
  network,
  apiUrl: apiText,
  appUrl: appText,
  wallet: process.env[walletVariable] ?? null,
});
await server.connect(new StdioServerTransport());
