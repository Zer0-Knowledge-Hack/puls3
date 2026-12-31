/**
 * A stdio MCP server over `@puls3_org/sdk` (ADR-0016 D3), the TypeScript
 * port of the Dart `puls3_mcp`: the same tools, arguments, results and error
 * lines.
 *
 * Every tool reads or prepares. None signs, funds, approves, rejects, rates
 * or submits a transaction: a prepared envelope is returned unsigned for a
 * wallet to sign, never sent.
 */
import { Server } from '@modelcontextprotocol/sdk/server/index.js';
import { CallToolRequestSchema, ListToolsRequestSchema } from '@modelcontextprotocol/sdk/types.js';
import {
  formatUsdc,
  InvalidArgument,
  Puls3ApiError,
  Puls3HttpError,
  Puls3NetworkError,
  Puls3ProtocolError,
  Puls3Timeout,
  SessionRequired,
  type AgentSummary,
  type CreateHireResult,
  type HireDetail,
  type PreparedTransaction,
  type TestRunResult,
} from '@puls3_org/sdk';

/** The tools this server offers, in the order `tools/list` returns them. Any other name is refused. */
export const toolNames = [
  'catalog_list',
  'catalog_get',
  'hire_start',
  'hire_get',
  'hire_prepare_complete',
  'hire_prepare_reject',
  'studio_test_run',
] as const;

/** The public address of the session wallet, which `hire_get` uses when the call names none. Not a secret. */
export const walletVariable = 'PULS3_WALLET';

/** The variable naming the Stellar network: `testnet` (the default) or `mainnet`. */
export const networkVariable = 'PULS3_NETWORK';

export const networkNames = ['testnet', 'mainnet'] as const;
export type NetworkName = (typeof networkNames)[number];

/**
 * The network [value] names: testnet when unset or blank, null when it names none.
 * `public`, the name `@puls3_org/sdk` reads in the same variable, is mainnet.
 */
export function parseNetwork(value: string | undefined): NetworkName | null {
  const name = (value ?? '').trim();
  if (name === '') return 'testnet';
  if (name === 'public') return 'mainnet';
  return networkNames.find((known) => known === name) ?? null;
}

/** The variable that seeds the wallet session once. */
export const refreshTokenVariable = 'PULS3_REFRESH_TOKEN';

/** The variable naming the web app of the API server, for the links `hire_start` returns. */
export const appUrlVariable = 'PULS3_APP_URL';

/** The public testnet server and its web app, the only pair known without configuration. */
const productionApiOrigin = 'https://puls3-testnet.api.serverpod.space';
const productionAppUrl = 'https://puls3.org';

/** What the hire and Studio tools answer when the server has no session. */
export const sessionMissing =
  'This tool needs a wallet session. In the app at https://puls3.org/, ' +
  'open the wallet sheet and use "Copy session for CLI". Then set ' +
  `${refreshTokenVariable} for this server once and restart it ` +
  '(docs/mcp/setup.md).';

/** What they answer when the server refuses the session. */
export const sessionRefused =
  'The server refused the wallet session: it ended (72 hours after the ' +
  'app created it) or it was revoked. Copy a new session for the CLI from ' +
  `the app, set ${refreshTokenVariable} and restart this server.`;

/** The SDK calls the tools make: a subset of `Puls3Sdk`, so tests can fake it. */
export interface McpSdk {
  readonly hasSession: boolean;
  listAgents(): Promise<AgentSummary[]>;
  getAgent(id: string): Promise<AgentSummary | null>;
  createHire(agentId: number, consumer: string, input: string, requestId: string): Promise<CreateHireResult>;
  getHire(hireId: number, consumer: string): Promise<HireDetail>;
  prepareComplete(hireId: number): Promise<PreparedTransaction>;
  prepareReject(hireId: number, reason: string): Promise<PreparedTransaction>;
  testRun(draftId: number, input: string): Promise<TestRunResult>;
}

/** The catalog of a network puls3 is not deployed on: no agents and no session. */
export function emptyCatalogSdk(): McpSdk {
  const unavailable = () => Promise.reject(new Error('puls3 is not deployed on this network'));
  return {
    hasSession: false,
    listAgents: () => Promise.resolve([]),
    getAgent: () => Promise.resolve(null),
    createHire: unavailable,
    getHire: unavailable,
    prepareComplete: unavailable,
    prepareReject: unavailable,
    testRun: unavailable,
  };
}

export interface Puls3McpOptions {
  sdk: McpSdk;
  /** The network [sdk] works on; testnet when omitted. Only the catalog tools work on mainnet. */
  network?: NetworkName;
  /** The server URL, as the errors name it. User info is removed. */
  apiUrl: string;
  /** The web app the hire links point to (`PULS3_APP_URL`). */
  appUrl?: string | null;
  /** The session wallet (`PULS3_WALLET`), which `hire_get` uses when the call names none. */
  wallet?: string | null;
  /** Where the detail of an unexpected error goes: stderr in the binary. Tokens are redacted first. */
  log?: (line: string) => void;
}

/** The result of `tools/call`. */
export interface ToolResult {
  [key: string]: unknown;
  content: { type: 'text'; text: string }[];
  isError?: boolean;
}

type Args = Record<string, unknown>;

const readOnly = { readOnlyHint: true, openWorldHint: true };
// The server stores a preparation; nothing is signed or sent.
const prepares = { readOnlyHint: false, destructiveHint: false, openWorldHint: true };

/** The tools as `tools/list` returns them: the Dart server's names, schemas and annotations. */
export const tools = [
  {
    name: 'catalog_list',
    description:
      'Every agent in the puls3 catalog: id, registry id, name, description, skills, price in USDC stroops, ' +
      'wallet, model, rating and paid hire count. `rating` is null when nobody has rated the agent.',
    inputSchema: { type: 'object', properties: {} },
    annotations: readOnly,
  },
  {
    name: 'catalog_get',
    description: 'One agent of the puls3 catalog by its id, for example agt-001 or studio-3.',
    inputSchema: {
      type: 'object',
      properties: { id: { type: 'string', description: 'The catalog id of the agent.' } },
      required: ['id'],
    },
    annotations: readOnly,
  },
  {
    name: 'hire_start',
    description:
      'Starts a hire of an agent for the session wallet and returns the persisted hire plus the unsigned ' +
      '`create_job` envelope. It does not sign or send it. Needs a wallet session.',
    inputSchema: {
      type: 'object',
      properties: {
        agentId: { type: 'integer', description: 'The registry id of the agent.' },
        input: { type: 'string', description: 'The input for the agent task.' },
        requestId: {
          type: 'string',
          description:
            'Idempotency key, unique per wallet. The same key returns the same hire; it is sent exactly as given.',
        },
        wallet: {
          type: 'string',
          description: 'The session wallet (G...). Optional when the server was started with PULS3_WALLET.',
        },
      },
      required: ['agentId', 'input', 'requestId'],
    },
    // Stores the hire and its preparation; nothing is signed or sent. The
    // same requestId returns the same hire, so a client may retry it.
    annotations: { ...prepares, idempotentHint: true },
  },
  {
    name: 'hire_get',
    description:
      'One hire of the session wallet: status, agent, price, input, result and deadlines. Needs a wallet session.',
    inputSchema: {
      type: 'object',
      properties: {
        hireId: { type: 'integer', description: 'The hire id.' },
        wallet: {
          type: 'string',
          description: 'The session wallet (G...). Optional when the server was started with PULS3_WALLET.',
        },
      },
      required: ['hireId'],
    },
    annotations: readOnly,
  },
  {
    name: 'hire_prepare_complete',
    description:
      'Prepares the unsigned escrow `complete` (approve) of a hire, for a wallet to sign. It does not sign or ' +
      'send it: approve in the app. Needs a wallet session.',
    inputSchema: {
      type: 'object',
      properties: { hireId: { type: 'integer', description: 'The hire id.' } },
      required: ['hireId'],
    },
    annotations: prepares,
  },
  {
    name: 'hire_prepare_reject',
    description:
      'Prepares the unsigned escrow `reject` of a hire, for a wallet to sign. It does not sign or send it: ' +
      'reject in the app. Needs a wallet session.',
    inputSchema: {
      type: 'object',
      properties: {
        hireId: { type: 'integer', description: 'The hire id.' },
        reason: { type: 'string', description: 'Why the result is rejected.' },
      },
      required: ['hireId', 'reason'],
    },
    annotations: prepares,
  },
  {
    name: 'studio_test_run',
    description:
      'Runs one of your Studio drafts on an input, without a hire. The draft id is required; there is no default ' +
      'draft. It uses one of the daily test runs of the builder. Needs a wallet session.',
    inputSchema: {
      type: 'object',
      properties: {
        draftId: { type: 'integer', description: 'The Studio draft id.' },
        input: { type: 'string', description: 'The input to run the draft on.' },
      },
      required: ['draftId', 'input'],
    },
    annotations: { openWorldHint: true },
  },
];

/** The MCP server, not yet connected to a transport. */
export function createPuls3McpServer(options: Puls3McpOptions): Server {
  const server = new Server(
    { name: 'puls3', version: '0.1.0' },
    {
      capabilities: { tools: {} },
      instructions:
        options.network === 'mainnet'
          ? 'Reads the puls3 agent catalog on the Stellar public network. The hire and Studio tools work on testnet only.'
          : 'Reads the puls3 agent catalog on Stellar testnet and, with a wallet session, starts and reads a hire, ' +
            'prepares its approve or reject and runs a Studio draft. The tools never sign or submit a transaction: a prepared ' +
            'envelope is for the wallet to sign in the app.',
    },
  );
  server.setRequestHandler(ListToolsRequestSchema, () => ({ tools }));
  server.setRequestHandler(CallToolRequestSchema, (request) =>
    callTool(options, request.params.name, request.params.arguments ?? {}),
  );
  return server;
}

/** Runs the tool [name] on [args]. Every failure is a tool error of one line, never a stack trace. */
export async function callTool(options: Puls3McpOptions, name: string, args: Args): Promise<ToolResult> {
  const apiUrl = redactedUrl(options.apiUrl);
  const wallet = (options.wallet ?? '').trim() === '' ? null : options.wallet!.trim();
  const { sdk } = options;
  // Hire and Studio tools on mainnet are not offered yet (#573): refuse them before any SDK call.
  if (
    options.network === 'mainnet' &&
    !name.startsWith('catalog_') &&
    (toolNames as readonly string[]).includes(name)
  ) {
    return error('NetworkUnavailable', `${name} works on testnet only; on mainnet only the catalog tools do.`);
  }
  try {
    switch (name) {
      case 'catalog_list':
        return json((await sdk.listAgents()).map(agentJson));
      case 'catalog_get': {
        const id = text(args, 'id').trim();
        if (id === '') return error('Usage', 'catalog_get needs an id.');
        const agent = await sdk.getAgent(id);
        return agent === null ? error('NotFound', `no agent with id ${id}`) : json(agentJson(agent));
      }
      case 'hire_start': {
        const appBase = appBaseUrl(options.apiUrl, options.appUrl);
        const agentId = whole(args, 'agentId');
        const input = text(args, 'input');
        const requestId = text(args, 'requestId');
        if (agentId === null || input.trim() === '' || requestId.trim() === '') {
          return error('Usage', 'hire_start needs an agentId, an input and a requestId.');
        }
        const named = text(args, 'wallet').trim();
        const consumer = named === '' ? wallet : named;
        // Without a session the missing session is the thing to fix first.
        if (!sdk.hasSession) throw new SessionRequired('createHire');
        if (consumer === null) {
          return error(
            'Usage',
            `hire_start needs the session wallet: pass wallet, or start the server with ${walletVariable}.`,
          );
        }
        // The requestId is the idempotency key and opaque: it is passed
        // exactly as given, never trimmed (#369, #405). So is the input.
        try {
          return json(startedHireJson(await sdk.createHire(agentId, consumer, input, requestId), appBase));
        } catch (e) {
          // The server answers AgentNotFound, with no message, for an agent
          // that is unknown or hidden (docs/architecture/api.md); the SDK then
          // fills the message with the code. Name the id, as catalog_get does
          // for NotFound, so a client knows what to fix.
          if (e instanceof Puls3ApiError && e.code === 'AgentNotFound' && e.message === e.code) {
            return error('AgentNotFound', `no visible agent with registry id ${agentId}`);
          }
          throw e;
        }
      }
      case 'hire_get': {
        const hireId = whole(args, 'hireId');
        if (hireId === null) return error('Usage', 'hire_get needs a hireId.');
        const named = text(args, 'wallet').trim();
        const consumer = named === '' ? wallet : named;
        // Without a session the missing session is the thing to fix first.
        if (!sdk.hasSession) throw new SessionRequired('getHire');
        if (consumer === null) {
          return error(
            'Usage',
            `hire_get needs the session wallet: pass wallet, or start the server with ${walletVariable}.`,
          );
        }
        return json(hireJson(await sdk.getHire(hireId, consumer)));
      }
      case 'hire_prepare_complete': {
        const hireId = whole(args, 'hireId');
        if (hireId === null) return error('Usage', 'hire_prepare_complete needs a hireId.');
        if (!sdk.hasSession) throw new SessionRequired('prepareComplete');
        return json(preparedJson(await sdk.prepareComplete(hireId)));
      }
      case 'hire_prepare_reject': {
        const hireId = whole(args, 'hireId');
        const reason = text(args, 'reason').trim();
        if (hireId === null || reason === '') return error('Usage', 'hire_prepare_reject needs a hireId and a reason.');
        if (!sdk.hasSession) throw new SessionRequired('prepareReject');
        return json(preparedJson(await sdk.prepareReject(hireId, reason)));
      }
      case 'studio_test_run': {
        const draftId = whole(args, 'draftId');
        const input = text(args, 'input');
        if (draftId === null || input.trim() === '')
          return error('Usage', 'studio_test_run needs a draftId and an input.');
        if (!sdk.hasSession) throw new SessionRequired('testRun');
        const run = await sdk.testRun(draftId, input);
        return json({ output: run.output, remainingDailyRuns: run.remainingDailyRuns });
      }
      default:
        return error('Usage', `no tool named ${name}; the tools are ${toolNames.join(', ')}.`);
    }
  } catch (e) {
    return failure(e, apiUrl, options.log ?? ((line) => process.stderr.write(`${line}\n`)));
  }
}

/** Maps the SDK's errors to a tool error, as the Dart server's `_guard`. */
function failure(e: unknown, apiUrl: string, log: (line: string) => void): ToolResult {
  if (e instanceof SessionRequired) return error('SessionUnavailable', sessionMissing);
  // The SDK refused an argument before calling the server.
  if (e instanceof InvalidArgument) return error('Usage', e.message);
  if (e instanceof Puls3ApiError) {
    // The SDK fills a missing message with the code; the Dart server prints none.
    return error(e.code, e.message === e.code ? '' : e.message);
  }
  if (e instanceof Puls3HttpError) {
    if (e.status === 401) return error('SessionExpired', sessionRefused);
    return error('Unreachable', `${apiUrl}: ${e.message}`);
  }
  if (e instanceof Puls3NetworkError || e instanceof Puls3ProtocolError || e instanceof Puls3Timeout) {
    return error('Unreachable', `${apiUrl}: ${e.message}`);
  }
  if (isFileSystemError(e)) {
    // The session file could not be read or written. Its path is not a
    // secret; its content never reaches an error.
    // Node's fs messages already name the path; add it only when missing.
    const path = e.path ?? '-';
    return error('SessionFile', e.message.includes(path) ? e.message : `${e.message}: ${path}`);
  }
  // Anything else: the detail goes to stderr for whoever runs the server,
  // never to the client.
  const kind = e instanceof Error ? e.name : typeof e;
  const detail = e instanceof Error ? `${e.message}\n${e.stack ?? ''}` : String(e);
  log(redactedTokens(`puls3-mcp: unexpected ${kind}: ${detail}`));
  return error('Internal', `unexpected ${kind}; see the server log`);
}

function isFileSystemError(e: unknown): e is Error & { code: string; path?: string } {
  if (!(e instanceof Error)) return false;
  const code = (e as unknown as { code?: unknown }).code;
  return typeof code === 'string' && /^E[A-Z]+$/.test(code);
}

/** The text argument [name], or '' when it is missing or not text. */
function text(args: Args, name: string): string {
  const value = args[name];
  return typeof value === 'string' ? value : '';
}

/** The whole-number argument [name], or null when it is missing or not a whole number. */
function whole(args: Args, name: string): number | null {
  const value = args[name];
  return typeof value === 'number' && Number.isSafeInteger(value) ? value : null;
}

/** The fields the tools return for an agent, named here so the output does not follow the SDK's model. */
export function agentJson(agent: AgentSummary): Record<string, unknown> {
  return {
    id: agent.id,
    registryId: agent.registryId,
    name: agent.name,
    description: agent.description,
    skills: agent.skills,
    priceUsdcStroops: agent.priceUsdcStroops,
    priceUsdc: formatUsdc(agent.priceUsdcStroops),
    wallet: agent.wallet,
    model: agent.model,
    // With no ratings, the catalog sends the starting value of the reputation formula (#670).
    rating: agent.paidHireCount === 0 ? null : agent.rating,
    paidHireCount: agent.paidHireCount,
  };
}

/** The fields `hire_get` returns, the same as `puls3 hire get --json`. */
export function hireJson(detail: HireDetail): Record<string, unknown> {
  return {
    id: detail.hire.id,
    status: detail.hire.status ?? 'open',
    agentId: detail.agent.id,
    agentName: detail.agent.name,
    consumer: detail.hire.consumer,
    priceUsdcStroops: detail.hire.price,
    priceUsdc: formatUsdc(detail.hire.price),
    jobId: detail.jobId,
    expiresAt: iso(detail.expiresAt),
    approvalDeadline: iso(detail.approvalDeadline),
    input: detail.input,
    result: detail.result,
    rejectReason: detail.rejectReason,
    paymentExplorerUrl: detail.paymentExplorerUrl,
  };
}

/**
 * The web app for [apiUrl], with no trailing slash: [appUrl] when configured,
 * puls3.org for the public testnet server, else null, so a local or staging
 * hire never links to production.
 */
function appBaseUrl(apiUrl: string, appUrl: string | null | undefined): string | null {
  const configured = (appUrl ?? '').trim();
  if (configured !== '') {
    const { origin, pathname } = new URL(configured);
    return `${origin}${pathname.replace(/\/+$/, '')}`;
  }
  return URL.canParse(apiUrl) && new URL(apiUrl).origin === productionApiOrigin ? productionAppUrl : null;
}

/**
 * The fields `hire_start` returns: the persisted hire and, when the server
 * prepared it, the unsigned `create_job` (the shape of #454).
 */
export function startedHireJson(result: CreateHireResult, appBase: string | null): Record<string, unknown> {
  // The web app uses hash URLs, so a path without `#` lands on the home page.
  const hireUrl = appBase === null ? null : `${appBase}/#/hires/${result.hire.id}`;
  const handOff =
    hireUrl === null
      ? `Sign and fund hire ${result.hire.id} with your wallet in the puls3 app of this server (My hires -> Needs your action); set ${appUrlVariable} to get a link.`
      : `Open ${hireUrl} in the app to sign and fund with your wallet.`;
  return {
    ...(hireUrl === null ? {} : { hireUrl }),
    hire: {
      id: result.hire.id,
      status: result.hire.status,
      agentId: result.hire.agentId,
      consumer: result.hire.consumer,
      priceUsdcStroops: result.hire.price,
      priceUsdc: formatUsdc(result.hire.price),
    },
    preparedCreateJob:
      result.preparedCreateJob === null
        ? null
        : preparedJson(
            result.preparedCreateJob,
            `Not signed and not sent. ${handOff} Headless signing of hire ${result.hire.id} via @puls3_org/cli is not yet available (the CLI currently offers hire get, hire prepare-complete and hire prepare-reject; @puls3_org/sdk exposes prepareCreateJob, prepareFund and submitEscrowCall).`,
          ),
  };
}

/** The fields the prepare tools return. `submitted` is always false: this server sends nothing. */
export function preparedJson(
  prepared: PreparedTransaction,
  next = 'Not signed and not sent. Approve or reject in the app at https://puls3.org/, where the wallet signs.',
): Record<string, unknown> {
  return {
    preparationId: prepared.preparationId,
    purpose: prepared.purpose,
    signer: prepared.signer,
    networkPassphrase: prepared.networkPassphrase,
    unsignedTransactionXdr: prepared.unsignedTransactionXdr,
    expiresAt: iso(prepared.expiresAt),
    submitted: false,
    next,
  };
}

function iso(time: Date | null): string | null {
  return time === null ? null : time.toISOString();
}

/**
 * [url] without its user info, so a `https://user:token@host/` never reaches
 * the client in an error. Text that is not a URL stays as it is.
 */
export function redactedUrl(url: string): string {
  let parsed: URL;
  try {
    parsed = new URL(url);
  } catch {
    return url;
  }
  if (parsed.username === '' && parsed.password === '') return url;
  parsed.username = '';
  parsed.password = '';
  return parsed.toString();
}

/** [text] with every refresh token (`sajrt:…`) and bearer token replaced. */
export function redactedTokens(text: string): string {
  return text
    .replace(/sajrt:[A-Za-z0-9+/=:_-]+/g, 'sajrt:[redacted]')
    .replace(/Bearer\s+[A-Za-z0-9._~+/=-]+/gi, 'Bearer [redacted]');
}

function json(value: unknown): ToolResult {
  return { content: [{ type: 'text', text: JSON.stringify(value) }] };
}

/** A one-line tool error. Every message is redacted, so a token quoted by the server or the network never reaches the client. */
function error(code: string, message: string): ToolResult {
  return { isError: true, content: [{ type: 'text', text: redactedTokens(`error: ${code}: ${message}`) }] };
}
