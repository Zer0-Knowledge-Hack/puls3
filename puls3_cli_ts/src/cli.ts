/**
 * `puls3`, the command line of puls3, on top of `@puls3_org/sdk` (ADR-0016
 * D3, #444). Commands, flags, output and exit codes are those of
 * `docs/cli/reference.md`, ported from the Dart CLI.
 *
 * It signs one thing only: `studio deploy`, with the key in
 * `PULS3_SECRET_KEY` and after the SDK's checks (ADR-0010). Every other
 * command reads, or prepares an unsigned envelope for the wallet to sign.
 */
import {
  ChainSubmissionFailed,
  InvalidArgument,
  Puls3ApiError,
  Puls3HttpError,
  Puls3NetworkError,
  Puls3ProtocolError,
  Puls3Timeout,
  SessionRequired,
  SignerRequired,
  SigningRefused,
  formatUsdc,
  type AgentHireStarted,
  type AgentManifestDraft,
  type AgentSummary,
  type DeploySession,
  type HireDetail,
  type PreparedTransaction,
  type Puls3Signer,
  type StudioDraft,
  type TestRunResult,
} from '@puls3_org/sdk';

import { optionsUsage, parseArgs, spec, UsageError, type ParsedLevel } from './args.js';
import { readCredential, runManifestLocally, LocalRunFailure } from './local_run.js';
import { codePoints, InvalidManifest, parseManifest, type AgentManifest } from './manifest.js';

/** The environment variable read when `--api` is not given. */
export const apiUrlVariable = 'PULS3_API_URL';
/** The session wallet's public address for `hire get` (not a secret). */
export const walletVariable = 'PULS3_WALLET';
/** Seeds the CLI session once (a secret). */
export const refreshTokenVariable = 'PULS3_REFRESH_TOKEN';
/** Where the rotated session is kept. */
/**
 * The SDK's session file for Node programs. It is not the Dart MCP server's
 * `PULS3_SESSION_FILE`: the two lock their files in ways that cannot see each
 * other, so they must never share one.
 */
export const sessionFileVariable = 'PULS3_NODE_SESSION_FILE';
/** The wallet's secret key, read only by `studio deploy` (a secret). */
export const secretKeyVariable = 'PULS3_SECRET_KEY';

/** The exit codes of `puls3`. `docs/cli/reference.md` lists them. */
export const ExitCodes = Object.freeze({
  ok: 0,
  /** The server or the model provider answered with an error code. */
  serverError: 1,
  /** The id names nothing on the server. */
  notFound: 3,
  /** The command line is wrong: unknown command, missing argument or API URL. */
  usage: 64,
  /** The manifest is invalid, or the input is over its limit. */
  invalidData: 65,
  /** The manifest or input file cannot be read. */
  noInput: 66,
  /** An error the CLI does not know: a bug, reported as one line. */
  internal: 70,
  /** The server or the model provider could not be reached, or the catalog is down. */
  unavailable: 69,
  /** The wallet session file could not be read or written. */
  sessionFile: 74,
  /** No wallet session, or the server refused it; or the deploy key is not the session wallet. */
  noSession: 77,
  /** A credential is missing: the model provider's for `run`, `PULS3_SECRET_KEY` for `studio deploy`. */
  missingCredential: 78,
});

/** The calls the CLI makes, so tests can pass a fake. `Puls3Sdk` implements them. */
export interface CliSdk {
  listAgents(): Promise<AgentSummary[]>;
  getAgent(id: string): Promise<AgentSummary | null>;
  getHire(hireId: number, consumer: string): Promise<HireDetail>;
  prepareComplete(hireId: number): Promise<PreparedTransaction>;
  prepareReject(hireId: number, reason: string): Promise<PreparedTransaction>;
  testRun(draftId: number, input: string): Promise<TestRunResult>;
  hireAgentAs(hiringAgentId: number, agentId: number, input: string, budgetUsdcStroops: number): Promise<AgentHireStarted>;
  listDrafts(): Promise<StudioDraft[]>;
  getDraft(draftId: number): Promise<StudioDraft>;
  saveDraft(
    draft: Partial<AgentManifestDraft>,
    options?: { draftId?: number; revision?: number; overwrite?: boolean },
  ): Promise<StudioDraft>;
  deploy(draftId: number, options?: { onState?: (session: DeploySession) => void }): Promise<DeploySession>;
}

/**
 * Opens an SDK on the server at [apiUrl]. With [signer] (only `studio
 * deploy`), the SDK signs in as the signer's wallet; without it, it uses the
 * CLI session. Throws a `TypeError` for a URL that is not absolute
 * http(s), and a file-system error (with `code`) when the session file
 * cannot be read or written.
 */
export type SdkConnector = (apiUrl: string, options: { signer?: Puls3Signer }) => CliSdk | Promise<CliSdk>;

/** Turns a secret key into a signer. Throws a `TypeError` for an invalid key, never echoing it. */
export type SignerFactory = (secretKey: string) => Puls3Signer;

export interface RunOptions {
  connect: SdkConnector;
  environment: Readonly<Record<string, string | undefined>>;
  out: (text: string) => void;
  err: (text: string) => void;
  signerOf?: SignerFactory;
  fetch?: typeof fetch;
  readFile?: (path: string) => Promise<string>;
  readStdin?: () => Promise<string>;
}

/**
 * [text] without terminal control characters (C0 except tab and newline,
 * DEL, C1, which includes the escape that starts ANSI sequences) and without
 * bidirectional overrides (U+202A to U+202E, U+2066 to U+2069). Text from
 * the server or an agent is untrusted: it cannot move the cursor, clear the
 * screen or disguise itself.
 */
export function printable(text: string): string {
  return text.replace(/[\u0000-\u0008\u000B-\u001F\u007F-\u009F‪-‮⁦-⁩]/g, '');
}

/** A line writer that cleans every line with [printable]. */
type Sink = (line?: string) => void;

const help = { name: 'help', help: 'Print this usage.' };
const json = { name: 'json', help: 'Print the result as JSON instead of text.' };

const cli = spec(
  [{ name: 'api', valueHelp: 'url', help: `The puls3 server URL. Defaults to $${apiUrlVariable}.` }],
  {
    catalog: spec([], { list: spec(), get: spec() }),
    run: spec(
      [
        { name: 'manifest', valueHelp: 'file.json', help: 'The agent manifest to run.' },
        { name: 'input', valueHelp: 'text', help: 'The input text, or - to read it from stdin.' },
        { name: 'input-file', valueHelp: 'path', help: 'Read the input from a file, or - for stdin.' },
      ],
      {},
      [json],
    ),
    hire: spec([], {
      get: spec([{ name: 'wallet', valueHelp: 'G...', help: `The session wallet. Defaults to $${walletVariable}.` }]),
      'prepare-complete': spec(),
      'prepare-reject': spec([{ name: 'reason', valueHelp: 'text', help: 'Why the result is rejected.' }]),
    }),
    studio: spec([], {
      'test-run': spec([
        { name: 'draft', valueHelp: 'id', help: 'The saved draft.' },
        { name: 'input', valueHelp: 'text', help: 'The test input.' },
      ]),
      'hire-as': spec([
        { name: 'as', valueHelp: 'agentId', help: 'Your live Studio agent that hires and pays.' },
        { name: 'agent', valueHelp: 'agentId', help: 'The catalog agent to hire.' },
        { name: 'input', valueHelp: 'text', help: 'The hire input.' },
        { name: 'budget', valueHelp: 'usdc', help: 'The most the hiring agent may pay, in USDC.' },
      ]),
      create: spec([{ name: 'manifest', valueHelp: 'file.json', help: 'The agent manifest to save as a new draft.' }]),
      update: spec([
        { name: 'draft', valueHelp: 'id', help: 'The draft to save a new revision of.' },
        { name: 'revision', valueHelp: 'n', help: 'The revision you are replacing, from `studio drafts`.' },
        { name: 'manifest', valueHelp: 'file.json', help: 'The agent manifest to save.' },
      ]),
      drafts: spec(),
      deploy: spec([{ name: 'draft', valueHelp: 'id', help: 'The draft to deploy.' }]),
    }),
  },
  [json],
);

/** `puls3 --help`. `test/reference_doc.test.ts` checks it against `docs/cli/reference.md`. */
export function usage(): string {
  return `Usage: puls3 [--api <url>] [--json] <command>

Commands:
  catalog list                        Every agent in the catalog.
  catalog get <id>                    One agent by its metadata id.
  hire get <id> [--wallet <G...>]     One of the session wallet's hires.
  hire prepare-complete <id>          The unsigned complete of a hire.
  hire prepare-reject <id> --reason <text>
                                      The unsigned reject of a hire.
  studio drafts                       The session wallet's drafts.
  studio create --manifest <file.json>
                                      Saves a manifest as a new draft.
  studio update --draft <id> --revision <n> --manifest <file.json>
                                      Replaces revision <n> of a draft. A
                                      newer revision is never overwritten.
  studio test-run --draft <id> --input <text>
                                      Runs a saved draft once.
  studio deploy --draft <id>          Deploys a draft as a live agent. Signs
                                      with $${secretKeyVariable}.
  studio hire-as --as <agentId> --agent <agentId> --input <text> --budget <usdc>
                                      Your live Studio agent hires and pays
                                      another agent with its custodied
                                      wallet. The server signs and runs it.
  run --manifest <file.json> (--input <text> | --input-file <path>)
                                      Runs an agent locally with your own
                                      model credential (CLOUDFLARE_ACCOUNT_ID
                                      and CLOUDFLARE_API_TOKEN, or
                                      ANTHROPIC_API_KEY). No server, no
                                      transaction.

Options:
${optionsUsage(cli)}

puls3 signs only \`studio deploy\`, with the key in $${secretKeyVariable}, after
checking what it signs. The prepare commands print the unsigned envelope for
the wallet to sign. Hire and Studio commands need a wallet session from the app.
Exit codes: 0 ok, 1 server or model error, 3 not found, 64 usage,
65 invalid manifest or input, 66 unreadable file, 69 unavailable,
70 internal error, 74 session file, 77 no session, 78 missing credential.

Hire and Studio commands use the wallet session in $${sessionFileVariable}, seeded
once from $${refreshTokenVariable}: copy it from the app's wallet sheet.`;
}

/** Runs `puls3` with [args] and returns the exit code. Success writes to `out`; every failure writes one `error: <code>: ...` line to `err`. */
export async function runPuls3(args: readonly string[], options: RunOptions): Promise<number> {
  const out: Sink = (line = '') => options.out(`${printable(line)}\n`);
  const err: Sink = (line = '') => options.err(`${printable(line)}\n`);
  const usageError = (message: string): number => {
    err(`error: Usage: ${message}`);
    err();
    err(usage());
    return ExitCodes.usage;
  };

  let parsed: ParsedLevel;
  try {
    parsed = parseArgs(args, cli);
  } catch (e) {
    if (e instanceof UsageError) return usageError(e.message);
    throw e;
  }
  const group = parsed.command;
  const action = group?.command ?? null;
  if ([parsed, group, action].some((level) => level?.flags.has('help') ?? false)) {
    out(usage());
    return ExitCodes.ok;
  }
  if (group === null) return usageError(parsed.rest.length === 0 ? 'Missing command.' : 'Unknown command.');
  const wantsJson = parsed.flags.has('json');

  if (group.name === 'run') {
    return runLocally(group, { json: wantsJson || group.flags.has('json'), out, err, usageError, options });
  }
  if (action === null) {
    return usageError(group.rest.length === 0 ? `Missing ${group.name} command.` : `Unknown ${group.name} command.`);
  }

  const call = callOf(group.name ?? '', action, options.environment);
  if (typeof call === 'string') return usageError(call);

  // Read before anything is sent: a missing or unusable file is not a server call.
  let manifest: AgentManifest | null = null;
  if (call.manifestPath !== undefined) {
    const read = await readManifest(call.manifestPath, options, err);
    if (typeof read === 'number') return read;
    manifest = read;
    if (manifest.subcontract !== null) {
      err('error: InvalidManifest: subcontract cannot be saved from the CLI yet (#456); set it in the app');
      return ExitCodes.invalidData;
    }
  }

  let signer: Puls3Signer | undefined;
  if (call.signs) {
    const secret = options.environment[secretKeyVariable]?.trim() ?? '';
    if (secret === '') {
      err(
        `error: MissingSecretKey: studio deploy signs with your wallet key: set ${secretKeyVariable} ` +
          '(see docs/infra/secrets.md). Nothing was sent.',
      );
      return ExitCodes.missingCredential;
    }
    try {
      signer = (options.signerOf ?? defaultSigner)(secret);
    } catch {
      err(`error: InvalidSecretKey: ${secretKeyVariable} is not a valid S... key. Nothing was sent.`);
      return ExitCodes.missingCredential;
    }
    const wallet = options.environment[walletVariable]?.trim() ?? '';
    if (wallet !== '' && wallet !== signer.publicKey()) {
      err(
        `error: WalletMismatch: ${secretKeyVariable} is the key of ${signer.publicKey()}, ` +
          `not of ${walletVariable} ${wallet}. Nothing was sent.`,
      );
      return ExitCodes.noSession;
    }
  }

  const apiText = (parsed.options.get('api') ?? options.environment[apiUrlVariable] ?? '').trim();
  if (apiText === '') return usageError(`Pass --api or set ${apiUrlVariable} to the puls3 server URL.`);

  let sdk: CliSdk;
  try {
    sdk = await options.connect(apiText, signer === undefined ? {} : { signer });
  } catch (e) {
    if (e instanceof TypeError) return usageError(`The API URL must be an absolute http or https URL: ${apiText}`);
    return failure(e, apiText, err);
  }

  try {
    return await call.run(sdk, { out, err, json: wantsJson, manifest });
  } catch (e) {
    return failure(e, apiText, err);
  }
}

/** Maps an error to its exit code and one `error:` line; an unknown one is `Internal`. */
function failure(e: unknown, apiText: string, err: Sink): number {
  if (e instanceof SessionRequired) {
    err(
      `error: SessionRequired: ${e.operation} needs a wallet session. ` +
        `Copy a session for the CLI from the app and set ${refreshTokenVariable}.`,
    );
    return ExitCodes.noSession;
  }
  if (e instanceof Puls3ApiError) {
    err(`error: ${e.code}: ${e.message}`);
    return e.code === 'AgentCatalogUnavailable' ? ExitCodes.unavailable : ExitCodes.serverError;
  }
  if (e instanceof Puls3HttpError) {
    if (e.status === 401) {
      err('error: Unauthorized: the server refused the wallet session. Copy a new CLI session from the app.');
      return ExitCodes.noSession;
    }
    err(`error: Unreachable: ${apiText}: ${e.message}`);
    return ExitCodes.unavailable;
  }
  if (e instanceof Puls3NetworkError || e instanceof Puls3ProtocolError) {
    err(`error: Unreachable: ${apiText}: ${e.message}`);
    return ExitCodes.unavailable;
  }
  if (e instanceof Puls3Timeout) {
    err(`error: Timeout: ${e.message}`);
    return ExitCodes.unavailable;
  }
  if (e instanceof SigningRefused || e instanceof ChainSubmissionFailed) {
    err(`error: ${e.code}: ${e.message}`);
    return ExitCodes.serverError;
  }
  if (e instanceof SignerRequired) {
    err(`error: SignerRequired: ${e.message}`);
    return ExitCodes.missingCredential;
  }
  if (e instanceof InvalidArgument) {
    err(`error: Usage: ${e.message}`);
    return ExitCodes.usage;
  }
  if (isFileSystemError(e)) {
    err(`error: SessionFile: ${e.message}: ${e.path ?? '-'}`);
    return ExitCodes.sessionFile;
  }
  // A bug or an error the SDK does not name: one line, never a stack trace.
  err(`error: Internal: ${e instanceof Error ? e.message : String(e)}`);
  return ExitCodes.internal;
}

function isFileSystemError(e: unknown): e is Error & { code: string; path?: string } {
  if (!(e instanceof Error)) return false;
  const code = (e as unknown as { code?: unknown }).code;
  return typeof code === 'string' && /^E[A-Z]+$/.test(code);
}

function defaultSigner(): Puls3Signer {
  throw new TypeError('no signer factory');
}

interface CallContext {
  out: Sink;
  err: Sink;
  json: boolean;
  manifest: AgentManifest | null;
}

interface Call {
  run: (sdk: CliSdk, context: CallContext) => Promise<number>;
  /** Read and checked before the SDK is opened. */
  manifestPath?: string;
  /** Whether the command signs (`studio deploy`). */
  signs?: boolean;
}

/** Checks `<group> <action>` before anything is opened, so a usage error never reaches the server. Returns the usage message on error. */
function callOf(group: string, action: ParsedLevel, environment: RunOptions['environment']): Call | string {
  const rest = action.rest;
  const option = (name: string) => action.options.get(name);
  switch (`${group} ${action.name}`) {
    case 'catalog list':
      if (rest.length > 0) return '`catalog list` takes no argument.';
      return {
        run: async (sdk, c) => {
          printList(c.out, await sdk.listAgents(), c.json);
          return ExitCodes.ok;
        },
      };

    case 'catalog get': {
      if (rest.length !== 1 || rest[0]!.trim() === '') return '`catalog get` takes one agent id.';
      const id = rest[0]!.trim();
      return {
        run: async (sdk, c) => {
          const agent = await sdk.getAgent(id);
          if (agent === null) {
            c.err(`error: NotFound: no agent with id ${id}`);
            return ExitCodes.notFound;
          }
          printAgent(c.out, agent, c.json);
          return ExitCodes.ok;
        },
      };
    }

    case 'hire get': {
      const hireId = positiveId(rest);
      if (hireId === null) return '`hire get` takes one hire id, 1 or more.';
      const wallet = (option('wallet') ?? environment[walletVariable] ?? '').trim();
      if (wallet === '') return `\`hire get\` needs the session wallet: pass --wallet or set ${walletVariable}.`;
      return {
        run: async (sdk, c) => {
          printHire(c.out, await sdk.getHire(hireId, wallet), c.json);
          return ExitCodes.ok;
        },
      };
    }

    case 'hire prepare-complete': {
      const hireId = positiveId(rest);
      if (hireId === null) return '`hire prepare-complete` takes one hire id, 1 or more.';
      return {
        run: async (sdk, c) => {
          printPrepared(c.out, await sdk.prepareComplete(hireId), c.json);
          return ExitCodes.ok;
        },
      };
    }

    case 'hire prepare-reject': {
      const hireId = positiveId(rest);
      if (hireId === null) return '`hire prepare-reject` takes one hire id, 1 or more.';
      const reason = (option('reason') ?? '').trim();
      if (reason === '') return '`hire prepare-reject` needs --reason <text>.';
      return {
        run: async (sdk, c) => {
          printPrepared(c.out, await sdk.prepareReject(hireId, reason), c.json);
          return ExitCodes.ok;
        },
      };
    }

    case 'studio test-run': {
      if (rest.length > 0) return '`studio test-run` takes only --draft and --input.';
      const draftId = positiveId([option('draft') ?? '']);
      if (draftId === null) return '`studio test-run` needs --draft <id>, 1 or more.';
      const input = option('input') ?? '';
      if (input.trim() === '') return '`studio test-run` needs --input <text>.';
      return {
        run: async (sdk, c) => {
          printTestRun(c.out, await sdk.testRun(draftId, input), c.json);
          return ExitCodes.ok;
        },
      };
    }

    case 'studio hire-as': {
      const message = '`studio hire-as` needs --as <agentId> --agent <agentId> --input <text> --budget <usdc>.';
      if (rest.length > 0) return message;
      const hiringAgentId = registryId(option('as'));
      const agentId = registryId(option('agent'));
      const input = option('input') ?? '';
      const budget = usdcStroops(option('budget'));
      if (hiringAgentId === null || agentId === null || input.trim() === '' || budget === null) return message;
      if (hiringAgentId === agentId) return '`studio hire-as`: an agent cannot hire itself.';
      return {
        run: async (sdk, c) => {
          printHireStarted(c.out, await sdk.hireAgentAs(hiringAgentId, agentId, input, budget), agentId, c.json);
          return ExitCodes.ok;
        },
      };
    }

    case 'studio drafts':
      if (rest.length > 0) return '`studio drafts` takes no argument.';
      return {
        run: async (sdk, c) => {
          printDrafts(c.out, await sdk.listDrafts(), c.json);
          return ExitCodes.ok;
        },
      };

    case 'studio create': {
      if (rest.length > 0) return '`studio create` takes only --manifest.';
      const path = (option('manifest') ?? '').trim();
      if (path === '') return '`studio create` needs --manifest <file.json>.';
      return {
        manifestPath: path,
        run: async (sdk, c) => {
          const saved = await sdk.saveDraft(draftOf(c.manifest!));
          printSavedDraft(c.out, saved, 'Created', c.json);
          return ExitCodes.ok;
        },
      };
    }

    case 'studio update': {
      if (rest.length > 0) return '`studio update` takes only --draft, --revision and --manifest.';
      const draftId = positiveId([option('draft') ?? '']);
      if (draftId === null) return '`studio update` needs --draft <id>, 1 or more.';
      const revision = positiveId([option('revision') ?? '']);
      if (revision === null) return '`studio update` needs --revision <n>, the revision `studio drafts` shows.';
      const path = (option('manifest') ?? '').trim();
      if (path === '') return '`studio update` needs --manifest <file.json>.';
      return {
        manifestPath: path,
        run: async (sdk, c) => {
          // The revision comes from the builder, not from a read just before
          // saving: an edit made in the app since they looked is a newer
          // revision, so the server answers DraftVersionConflict instead of
          // overwriting it.
          const saved = await sdk.saveDraft(draftOf(c.manifest!), { draftId, revision });
          printSavedDraft(c.out, saved, 'Saved', c.json);
          return ExitCodes.ok;
        },
      };
    }

    case 'studio deploy': {
      if (rest.length > 0) return '`studio deploy` takes only --draft.';
      const draftId = positiveId([option('draft') ?? '']);
      if (draftId === null) return '`studio deploy` needs --draft <id>, 1 or more.';
      return {
        signs: true,
        run: async (sdk, c) => {
          const transactions: string[] = [];
          let last = '';
          // The hash of the register_full the server prepared, held until a
          // later state shows it was submitted. The SDK reports a preparation
          // before it checks its expiry, and replaces an expired one without
          // signing it, so a hash is listed only once the deploy moved past
          // the signature it was waiting for.
          let pending: string | null = null;
          // With --json, progress goes to stderr so stdout stays one JSON document.
          const progress = c.json ? c.err : c.out;
          const session = await sdk.deploy(draftId, {
            onState: (s) => {
              if (s.state === awaitingRegistration) {
                pending = s.preparation?.transaction ?? null;
              } else {
                if (pending !== null && !transactions.includes(pending)) transactions.push(pending);
                pending = null;
              }
              if (s.state !== last) {
                last = s.state;
                progress(`state        ${s.state}`);
              }
            },
          });
          printDeployed(c.out, draftId, session, transactions, c.json);
          return ExitCodes.ok;
        },
      };
    }
  }
  return 'Unknown command.';
}

/** The deploy state whose preparation the builder's key signs. */
const awaitingRegistration = 'awaitingRegistrationSignature';

/** The manifest at [path], or the exit code after one error line. */
async function readManifest(path: string, options: RunOptions, err: Sink): Promise<AgentManifest | number> {
  let text: string;
  try {
    text = await (options.readFile ?? defaultReadFile)(path);
  } catch (e) {
    err(`error: ManifestUnreadable: ${path}: ${reason(e)}`);
    return ExitCodes.noInput;
  }
  let json: unknown;
  try {
    json = JSON.parse(text);
  } catch (e) {
    err(`error: InvalidManifest: ${path} is not JSON: ${e instanceof Error ? e.message : String(e)}`);
    return ExitCodes.invalidData;
  }
  try {
    return parseManifest(json);
  } catch (e) {
    if (e instanceof InvalidManifest) {
      err(`error: InvalidManifest: ${e.message}`);
      return ExitCodes.invalidData;
    }
    throw e;
  }
}

/** The Studio draft of a checked manifest. */
function draftOf(manifest: AgentManifest): Partial<AgentManifestDraft> {
  return {
    name: manifest.name,
    description: manifest.description,
    skills: manifest.skills.map((s) => ({ id: s.id, name: s.name, description: s.description, tags: [...s.tags] })),
    model: { provider: manifest.model.provider, id: manifest.model.id },
    systemPrompt: manifest.systemPrompt,
    inputType: manifest.inputType,
    inputMaxChars: manifest.inputMaxChars,
    outputType: manifest.outputType,
    outputMaxChars: manifest.outputMaxChars,
    price: { asset: 'USDC', amount: manifest.price },
  };
}

function reason(e: unknown): string {
  if (e instanceof Error) {
    const code = (e as { code?: unknown }).code;
    return code === 'ENOENT' ? 'No such file or directory' : e.message;
  }
  return String(e);
}

async function defaultReadFile(path: string): Promise<string> {
  const { readFile } = await import('node:fs/promises');
  return readFile(path, 'utf8');
}

async function defaultReadStdin(): Promise<string> {
  const chunks: Buffer[] = [];
  for await (const chunk of process.stdin) chunks.push(chunk as Buffer);
  return Buffer.concat(chunks).toString('utf8');
}

/** [value] as a registry agent id (the contract's u32, from 0), or null. */
function registryId(value: string | undefined): number | null {
  const text = (value ?? '').trim();
  if (!/^\d+$/.test(text)) return null;
  const id = Number(text);
  return id <= 0xffffffff ? id : null;
}

/** [value] in USDC (up to 7 decimals) as USDC stroops of 1 or more, or null. */
function usdcStroops(value: string | undefined): number | null {
  const match = /^(\d+)(?:\.(\d{1,7}))?$/.exec((value ?? '').trim());
  if (match === null) return null;
  const stroops = Number(match[1]) * 10_000_000 + Number((match[2] ?? '').padEnd(7, '0'));
  return stroops >= 1 && Number.isSafeInteger(stroops) ? stroops : null;
}

/** The single value of [rest] as an id of 1 or more, or null. */
function positiveId(rest: readonly string[]): number | null {
  if (rest.length !== 1) return null;
  const text = rest[0]!.trim();
  if (!/^\d+$/.test(text)) return null;
  const id = Number(text);
  return id >= 1 && Number.isSafeInteger(id) ? id : null;
}

function isoOrNull(time: Date | null | undefined): string | null {
  return time === null || time === undefined ? null : time.toISOString();
}

function time(value: Date | null | undefined): string {
  return isoOrNull(value) ?? '-';
}

function printList(out: Sink, agents: AgentSummary[], json: boolean): void {
  if (json) {
    out(JSON.stringify(agents.map(agentJson)));
    return;
  }
  out(`${agents.length} ${agents.length === 1 ? 'agent' : 'agents'}`);
  for (const agent of agents) {
    out(
      `${agent.id.padEnd(10)} #${String(agent.registryId).padEnd(4)} ` +
        `${formatUsdc(agent.priceUsdcStroops).padStart(10)} USDC  ` +
        `${agent.rating.toFixed(1)}  ${agent.name}`,
    );
  }
}

function printAgent(out: Sink, agent: AgentSummary, json: boolean): void {
  if (json) {
    out(JSON.stringify(agentJson(agent)));
    return;
  }
  const hires = agent.paidHireCount === 1 ? '1 paid hire' : `${agent.paidHireCount} paid hires`;
  out(`${agent.id}  ${agent.name}`);
  out(`registry id  ${agent.registryId}`);
  out(`price        ${formatUsdc(agent.priceUsdcStroops)} USDC`);
  out(`rating       ${agent.rating.toFixed(1)} (${hires})`);
  out(`skills       ${agent.skills.join(', ')}`);
  out(`model        ${agent.model ?? '-'}`);
  out(`wallet       ${agent.wallet ?? '-'}`);
  out();
  out(agent.description);
}

/** The fields `--json` prints, named so the output does not change when the model gains a field. */
function agentJson(agent: AgentSummary): Record<string, unknown> {
  return {
    id: agent.id,
    registryId: agent.registryId,
    name: agent.name,
    description: agent.description,
    skills: agent.skills,
    priceUsdcStroops: agent.priceUsdcStroops,
    wallet: agent.wallet,
    model: agent.model,
    rating: agent.rating,
    paidHireCount: agent.paidHireCount,
  };
}

/** The hire status as the API names it; a hire with no job yet is `open`. */
function status(detail: HireDetail): string {
  return detail.hire.status ?? 'open';
}

function printHire(out: Sink, detail: HireDetail, json: boolean): void {
  if (json) {
    out(
      JSON.stringify({
        id: detail.hire.id,
        status: status(detail),
        agentId: detail.agent.id,
        agentName: detail.agent.name,
        consumer: detail.hire.consumer,
        priceUsdcStroops: detail.hire.price,
        jobId: detail.jobId,
        expiresAt: isoOrNull(detail.expiresAt),
        approvalDeadline: isoOrNull(detail.approvalDeadline),
        input: detail.input,
        result: detail.result,
        rejectReason: detail.rejectReason,
        paymentExplorerUrl: detail.paymentExplorerUrl,
      }),
    );
    return;
  }
  const hire = detail.hire;
  out(`hire ${hire.id}  ${status(detail)}`);
  out(`agent        ${detail.agent.id}  ${detail.agent.name}`);
  out(`price        ${formatUsdc(hire.price)} USDC`);
  out(`job id       ${detail.jobId ?? '-'}`);
  out(`expires      ${time(detail.expiresAt)}`);
  out(`approve by   ${time(detail.approvalDeadline)}`);
  out(`payment      ${detail.paymentExplorerUrl ?? '-'}`);
  if (detail.rejectReason !== null) out(`rejected     ${detail.rejectReason}`);
  out();
  out('input');
  out(detail.input);
  if (detail.result !== null) {
    out();
    out('result');
    out(detail.result);
  }
}

function printPrepared(out: Sink, prepared: PreparedTransaction, json: boolean): void {
  if (json) {
    out(
      JSON.stringify({
        preparationId: prepared.preparationId,
        purpose: prepared.purpose,
        signer: prepared.signer,
        networkPassphrase: prepared.networkPassphrase,
        unsignedTransactionXdr: prepared.unsignedTransactionXdr,
        expiresAt: isoOrNull(prepared.expiresAt),
      }),
    );
    return;
  }
  out(`preparation  ${prepared.preparationId}`);
  out(`purpose      ${prepared.purpose}`);
  out(`signer       ${prepared.signer}`);
  out(`network      ${prepared.networkPassphrase}`);
  out(`expires      ${time(prepared.expiresAt)}`);
  out();
  out('unsigned transaction (not signed, not submitted):');
  out(prepared.unsignedTransactionXdr ?? '-');
}

function printHireStarted(out: Sink, started: AgentHireStarted, agentId: number, json: boolean): void {
  if (json) {
    out(JSON.stringify({ hireId: started.hireId, hiringWallet: started.hiringWallet, state: started.state }));
    return;
  }
  out(`Hire ${started.hireId} of agent ${agentId} ${started.state}.`);
  out(`Paid by ${started.hiringWallet} (custodied, server-signed).`);
  out(
    "create_job, fund, the agent's submit and complete follow on the server; " +
      `their tx hashes are in the server log ([agent-hire]) and on stellar.expert for ${started.hiringWallet}.`,
  );
}

function printTestRun(out: Sink, run: TestRunResult, json: boolean): void {
  if (json) {
    out(JSON.stringify({ output: run.output, remainingDailyRuns: run.remainingDailyRuns }));
    return;
  }
  const left = run.remainingDailyRuns === 1 ? '1 test run left today' : `${run.remainingDailyRuns} test runs left today`;
  out(run.output);
  out();
  out(left);
}

function draftJson(draft: StudioDraft): Record<string, unknown> {
  return {
    draftId: draft.draftId,
    name: draft.manifest.name,
    revision: draft.revision,
    deployState: draft.deployState,
    liveVersion: draft.liveVersion,
    agentId: draft.agentId,
  };
}

function printDrafts(out: Sink, drafts: StudioDraft[], json: boolean): void {
  if (json) {
    out(JSON.stringify(drafts.map(draftJson)));
    return;
  }
  out(`${drafts.length} ${drafts.length === 1 ? 'draft' : 'drafts'}`);
  for (const d of drafts) {
    out(
      `#${String(d.draftId).padEnd(6)} rev ${String(d.revision).padEnd(4)} ` +
        `${d.deployState.padEnd(10)} ${(d.agentId ?? '-').padEnd(12)} ${d.manifest.name ?? '-'}`,
    );
  }
}

function printSavedDraft(out: Sink, draft: StudioDraft, verb: 'Created' | 'Saved', json: boolean): void {
  if (json) {
    out(JSON.stringify(draftJson(draft)));
    return;
  }
  out(`${verb} draft ${draft.draftId}, revision ${draft.revision} (${draft.deployState}).`);
  out(`Next: puls3 studio test-run --draft ${draft.draftId} --input <text>, then puls3 studio deploy --draft ${draft.draftId}.`);
}

function printDeployed(out: Sink, draftId: number, session: DeploySession, transactions: string[], json: boolean): void {
  if (json) {
    out(
      JSON.stringify({
        draftId,
        state: session.state,
        agentId: session.agentId,
        agentWallet: session.agentWallet,
        transactions,
      }),
    );
    return;
  }
  out();
  out(`Draft ${draftId} is ${session.state}.`);
  out(`agent id     ${session.agentId ?? '-'}`);
  out(`agent wallet ${session.agentWallet ?? '-'}`);
  out('transactions signed with your key:');
  for (const hash of transactions) out(`  ${hash}`);
  if (transactions.length === 0) out('  -');
}

/** `puls3 run`: runs a manifest on this machine with the builder's own model credential. */
async function runLocally(
  run: ParsedLevel,
  context: { json: boolean; out: Sink; err: Sink; usageError: (message: string) => number; options: RunOptions },
): Promise<number> {
  const { out, err, usageError, options } = context;
  const positional = run.rest;
  const manifestOption = run.options.get('manifest');
  if (positional.length > 1 || (manifestOption !== undefined && positional.length > 0)) {
    return usageError('`run` takes one manifest file.');
  }
  const manifestPath = (manifestOption ?? positional[0] ?? '').trim();
  if (manifestPath === '') return usageError('Pass --manifest <file.json>.');
  const inputText = run.options.get('input');
  const inputPath = run.options.get('input-file');
  if ((inputText === undefined) === (inputPath === undefined)) {
    return usageError('Pass exactly one of --input <text> and --input-file <path>.');
  }

  const fail = (code: string, message: string, exit: number): number => {
    err(`error: ${code}: ${message}`);
    return exit;
  };

  const manifest = await readManifest(manifestPath, options, err);
  if (typeof manifest === 'number') return manifest;

  let input: string;
  if (inputText === '-' || inputPath === '-') {
    input = await (options.readStdin ?? defaultReadStdin)();
  } else if (inputText !== undefined) {
    input = inputText;
  } else {
    try {
      input = await (options.readFile ?? defaultReadFile)(inputPath!);
    } catch (e) {
      return fail('InputUnreadable', `${inputPath}: ${reason(e)}`, ExitCodes.noInput);
    }
  }

  // Checked before the credential, so a builder sees it without one.
  const inputChars = codePoints(input);
  if (inputChars > manifest.inputMaxChars) {
    return fail(
      'InputTooLong',
      `the input is ${inputChars} characters; the manifest allows ${manifest.inputMaxChars}`,
      ExitCodes.invalidData,
    );
  }

  const provider = manifest.model.provider;
  const { credential, missing } = readCredential(provider, options.environment);
  if (credential === null) {
    if (missing.length === 0) return fail('UnsupportedProvider', `puls3 run cannot call ${provider}`, ExitCodes.invalidData);
    return fail(
      'MissingCredential',
      `${provider} runs with your own credential: set ${missing.join(' and ')}`,
      ExitCodes.missingCredential,
    );
  }

  const started = Date.now();
  let output: string;
  try {
    output = await runManifestLocally(manifest, input, { credential, fetch: options.fetch ?? fetch });
  } catch (e) {
    if (e instanceof LocalRunFailure) {
      return fail(e.code, e.message, e.unreachable ? ExitCodes.unavailable : ExitCodes.serverError);
    }
    throw e;
  }
  const elapsedMs = Date.now() - started;

  if (context.json) {
    out(
      JSON.stringify({
        output,
        model: `${provider}/${manifest.model.id}`,
        inputChars,
        outputChars: codePoints(output),
        elapsedMs,
      }),
    );
  } else {
    out(output);
  }
  return ExitCodes.ok;
}
