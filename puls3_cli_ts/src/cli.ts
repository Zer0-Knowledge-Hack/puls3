/**
 * `puls3`, the command line of puls3, on top of `@puls3_org/sdk` (ADR-0016
 * D3, #444). Commands, flags, output and exit codes are those of
 * `docs/cli/reference.md`, ported from the Dart CLI.
 *
 * It signs transactions in one command only: `studio deploy`, with a saved
 * key (`--key`, #468) or `PULS3_SECRET_KEY`, after the SDK's checks
 * (ADR-0010). With `--key`, the other Studio commands sign in with that key
 * (a SEP-10 challenge, never submitted). Every other command reads, or
 * prepares an unsigned envelope for the wallet to sign.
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
import {
  classifySecret,
  fileKeyStore,
  fundWithFriendbot,
  isKeyName,
  KeyExists,
  keysDirectory,
  newSecretSeed,
  shortAddress,
  xlmBalance,
  type KeyStore,
  type SavedKey,
} from './keys.js';
import { codePoints, InvalidManifest, parseManifest, type AgentManifest } from './manifest.js';
import {
  askServerNetwork,
  cliNetworks,
  isDeployed,
  isServerUrl,
  networkNames,
  serverNetworkProblem,
  testnetApiUrl,
  type CliNetwork,
  type NetworkName,
} from './networks.js';
import { SessionOfAnotherNetwork } from './session_file.js';

/** The environment variable read when `--api` is not given. */
export const apiUrlVariable = 'PULS3_API_URL';
/** The public testnet server, used when neither `--api` nor `PULS3_API_URL` is set. */
export const defaultApiUrl = testnetApiUrl;

/** `--api`, else `PULS3_API_URL`, else the server of [network], or null when it has none. */
function apiUrlOf(option: string | undefined, environment: RunOptions['environment'], network: CliNetwork) {
  for (const value of [option, environment[apiUrlVariable]]) {
    const text = (value ?? '').trim();
    if (text !== '') return text;
  }
  return network.apiUrl;
}
/** The session wallet's public address for `hire get` (not a secret). */
export const walletVariable = 'PULS3_WALLET';
/** Seeds the CLI session once, on testnet (a secret). Mainnet has its own: `CliNetwork.refreshTokenVariable`. */
export const refreshTokenVariable = cliNetworks.testnet.refreshTokenVariable;
/** Where the rotated session is kept. */
/**
 * The SDK's session file for Node programs. It is not the Dart MCP server's
 * `PULS3_SESSION_FILE`: the two lock their files in ways that cannot see each
 * other, so they must never share one.
 */
export const sessionFileVariable = 'PULS3_NODE_SESSION_FILE';
/** The wallet's secret key, read only by `studio deploy` (a secret). */
export const secretKeyVariable = 'PULS3_SECRET_KEY';
/** The network of the key in [secretKeyVariable]: `testnet` (the default) or `public` (ADR-0017). */
export const keyNetworkVariable = 'PULS3_NETWORK';
/** The name of a saved key (`puls3 keys create`) that `studio deploy` and `whoami` use (not a secret). */
export const keyNameVariable = 'PULS3_KEY_NAME';

/** The exit codes of `puls3`. `docs/cli/reference.md` lists them. */
export const ExitCodes = Object.freeze({
  ok: 0,
  /** The server or the model provider answered with an error code. */
  serverError: 1,
  /** The confirmation of a mainnet publication was declined. */
  declined: 2,
  /** The id names nothing on the server. */
  notFound: 3,
  /** The command line is wrong: unknown command, missing argument or API URL. */
  usage: 64,
  /** The manifest is invalid or would drop a subcontract, or the input is over its limit. */
  invalidData: 65,
  /** The manifest or input file cannot be read. */
  noInput: 66,
  /** An error the CLI does not know: a bug, reported as one line. */
  internal: 70,
  /** The server or the model provider could not be reached, or the catalog is down. */
  unavailable: 69,
  /** The wallet session file or a saved key could not be read or written. */
  sessionFile: 74,
  /** No wallet session, or the server refused it; or the key is not the wallet's. */
  noSession: 77,
  /** A credential is missing or is not a key: the model provider's for `run`, the key for `studio deploy`. */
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
  hireAgentAs(
    hiringAgentId: number,
    agentId: number,
    input: string,
    budgetUsdcStroops: number,
  ): Promise<AgentHireStarted>;
  listDrafts(): Promise<StudioDraft[]>;
  getDraft(draftId: number): Promise<StudioDraft>;
  saveDraft(
    draft: Partial<AgentManifestDraft>,
    options?: { draftId?: number; revision?: number; overwrite?: boolean },
  ): Promise<StudioDraft>;
  deploy(draftId: number, options?: { onState?: (session: DeploySession) => void }): Promise<DeploySession>;
}

/**
 * Opens an SDK on [network], on the server at [apiUrl]. With [signer] (only `studio
 * deploy`), the SDK signs in as the signer's wallet; without it, it uses the
 * CLI session when [withSession] is true, and none otherwise. Throws a `TypeError` for a URL that is not absolute
 * http(s), and a file-system error (with `code`) when the session file
 * cannot be read or written.
 */
export type SdkConnector = (
  apiUrl: string,
  options: { network: CliNetwork; signer?: Puls3Signer; withSession: boolean },
) => CliSdk | Promise<CliSdk>;

/** Turns a secret key of [network] into a signer. Throws a `TypeError` for an invalid key, never echoing it. */
export type SignerFactory = (secretKey: string, network: CliNetwork['keyNetwork']) => Puls3Signer;

export interface RunOptions {
  connect: SdkConnector;
  environment: Readonly<Record<string, string | undefined>>;
  out: (text: string) => void;
  err: (text: string) => void;
  signerOf?: SignerFactory;
  fetch?: typeof fetch;
  readFile?: (path: string) => Promise<string>;
  readStdin?: () => Promise<string>;
  /** Where `puls3 keys` keeps keys. Defaults to files in [keysDirectory]. */
  keys?: KeyStore;
  /** A new secret seed for `keys create`. Defaults to `node:crypto`. */
  newSecret?: () => string;
  /** Asks the person at the terminal a yes/no question. Left out when there is no terminal. */
  confirm?: (question: string) => Promise<boolean>;
  /** The networks. Defaults to [cliNetworks]; tests pass a mainnet with contracts. */
  networks?: Readonly<Record<NetworkName, CliNetwork>>;
}

/**
 * [text] without terminal control characters (C0 except tab and newline,
 * DEL, C1, which includes the escape that starts ANSI sequences) and without
 * bidirectional overrides (U+202A to U+202E, U+2066 to U+2069). Text from
 * the server or an agent is untrusted: it cannot move the cursor, clear the
 * screen or disguise itself.
 */
export function printable(text: string): string {
  // eslint-disable-next-line no-control-regex -- control characters are what this removes.
  return text.replace(/[\u0000-\u0008\u000B-\u001F\u007F-\u009F‪-‮⁦-⁩]/g, '');
}

/** A line writer that cleans every line with [printable]. */
type Sink = (line?: string) => void;

const json = { name: 'json', help: 'Print the result as JSON instead of text.' };
const keyOption = {
  name: 'key',
  valueHelp: 'name',
  help: 'A key saved with `puls3 keys create`: sign in with it instead of the app session.',
};

const networkOption = {
  name: 'network',
  valueHelp: 'name',
  help: 'testnet (the default) or mainnet. It selects what is signed for and the default server.',
};

/** Every command and option the CLI parses. `scripts/reference.mjs` writes `docs/cli/commands.md` from it. */
export const commandLine = spec(
  [
    {
      name: 'api',
      valueHelp: 'url',
      help: `The puls3 server URL. Defaults to $${apiUrlVariable}, else the network's public server.`,
    },
    networkOption,
  ],
  {
    catalog: spec([], { list: spec([networkOption]), get: spec([networkOption]) }),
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
      get: spec([
        { name: 'wallet', valueHelp: 'G...', help: `The session wallet. Defaults to $${walletVariable}.` },
        networkOption,
      ]),
      'prepare-complete': spec([networkOption]),
      'prepare-reject': spec([
        { name: 'reason', valueHelp: 'text', help: 'Why the result is rejected.' },
        networkOption,
      ]),
    }),
    keys: spec([], {
      create: spec(
        [
          {
            name: 'name',
            valueHelp: 'name',
            help: 'The key name: lowercase letters, digits and dashes. Default: the network name.',
          },
          networkOption,
        ],
        {},
        [{ name: 'testnet', help: 'The same as `--network testnet`, which is the default.' }],
      ),
      list: spec(),
      remove: spec(),
    }),
    whoami: spec([keyOption, networkOption]),
    studio: spec([], {
      'test-run': spec([
        { name: 'draft', valueHelp: 'id', help: 'The saved draft.' },
        { name: 'input', valueHelp: 'text', help: 'The test input.' },
        keyOption,
        networkOption,
      ]),
      'hire-as': spec([
        { name: 'as', valueHelp: 'agentId', help: 'Your live Studio agent that hires and pays.' },
        { name: 'agent', valueHelp: 'agentId', help: 'The catalog agent to hire.' },
        { name: 'input', valueHelp: 'text', help: 'The hire input.' },
        { name: 'budget', valueHelp: 'usdc', help: 'The most the hiring agent may pay, in USDC.' },
        networkOption,
      ]),
      create: spec([
        { name: 'manifest', valueHelp: 'file.json', help: 'The agent manifest to save as a new draft.' },
        keyOption,
        networkOption,
      ]),
      update: spec([
        { name: 'draft', valueHelp: 'id', help: 'The draft to save a new revision of.' },
        { name: 'revision', valueHelp: 'n', help: 'The revision you are replacing, from `studio drafts`.' },
        { name: 'manifest', valueHelp: 'file.json', help: 'The agent manifest to save.' },
        keyOption,
        networkOption,
      ]),
      drafts: spec([keyOption, networkOption]),
      deploy: spec([{ name: 'draft', valueHelp: 'id', help: 'The draft to deploy.' }, keyOption, networkOption], {}, [
        { name: 'yes', help: 'Publish on mainnet without asking for confirmation, for scripts.' },
      ]),
    }),
  },
  [json],
);

/** `puls3 --help`. `test/reference_doc.test.ts` checks it against `docs/cli/reference.md`. */
export function usage(): string {
  return `Usage: puls3 [--network <name>] [--api <url>] [--json] <command>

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
  studio deploy --draft <id> [--key <name>] [--yes]
                                      Deploys a draft as a live agent. Signs
                                      with the saved key, or $${secretKeyVariable}.
                                      On mainnet it asks for confirmation;
                                      --yes skips the question.
  studio hire-as --as <agentId> --agent <agentId> --input <text> --budget <usdc>
                                      Your live Studio agent hires and pays
                                      another agent with its custodied
                                      wallet. The server signs and runs it.
  keys create [--network <name>] [--name <name>]
                                      Creates a key of one network on this
                                      machine and prints only its public
                                      address. Friendbot funds a testnet key;
                                      nothing funds a mainnet key.
  keys list                           The keys saved on this machine.
  keys remove <name>                  Deletes a saved key.
  whoami [--key <name>]               Which wallet the session and the key
                                      act for, and the key's XLM.
  run --manifest <file.json> (--input <text> | --input-file <path>)
                                      Runs an agent locally with your own
                                      model credential (CLOUDFLARE_ACCOUNT_ID
                                      and CLOUDFLARE_API_TOKEN, or
                                      ANTHROPIC_API_KEY). No server, no
                                      transaction.

Options:
${optionsUsage(commandLine)}

Every command works on testnet unless you pass --network mainnet, before or
after the command. Each network has its own sessions, keys, drafts, agents and
hires. The CLI asks the server for its network and stops before it sends
anything else when it is not the one you chose.

puls3 signs transactions only in \`studio deploy\`, with a saved key (--key) or
$${secretKeyVariable}, after checking what it signs. With --key, the other Studio
commands sign in with that key instead of the app session; the key then signs
only the sign-in challenge, which is never submitted. The prepare commands print
the unsigned envelope for the wallet to sign.
Exit codes: 0 ok, 1 server or model error, 2 declined, 3 not found, 64 usage,
65 invalid manifest or input, or a studio update that would drop a subcontract
(SubcontractDropped), 66 unreadable file, 69 unavailable, 70 internal error,
74 session or key file, 77 no session or wrong wallet, 78 missing credential.

Hire and Studio commands use the wallet session in $${sessionFileVariable}, seeded
once from $${refreshTokenVariable}, or from $${cliNetworks.mainnet.refreshTokenVariable}
on mainnet: copy it from the app's wallet sheet.`;
}

/** Runs `puls3` with [args] and returns the exit code. Success writes to `out`; every failure writes one `error: <code>: ...` line to `err`. */
export async function runPuls3(args: readonly string[], options: RunOptions): Promise<number> {
  const out: Sink = (line = '') => options.out(`${printable(line)}\n`);
  // Set once the network of a Studio command is known: a draft exists on one
  // network only, so every error of these commands names it.
  let errorSuffix = '';
  const err: Sink = (line = '') =>
    options.err(`${printable(line.startsWith('error: ') ? `${line}${errorSuffix}` : line)}\n`);
  const usageError = (message: string): number => {
    err(`error: Usage: ${message}`);
    err();
    err(usage());
    return ExitCodes.usage;
  };

  let parsed: ParsedLevel;
  try {
    parsed = parseArgs(args, commandLine);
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

  const networks = options.networks ?? cliNetworks;
  const named = namedNetwork(parsed, group, action);
  if (named instanceof UsageError) return usageError(named.message);
  // Commands with no network: a chosen one would be ignored, so it is refused.
  if (group.name === 'run' || (group.name === 'keys' && (action?.name === 'list' || action?.name === 'remove'))) {
    if (named !== undefined) return usageError(`\`${groupAction(group, action)}\` takes no --network.`);
  }
  const name = networkNames.find((known) => known === (named ?? 'testnet'));
  const network = name === undefined ? undefined : networks[name];
  const apiText = network === undefined ? null : apiUrlOf(parsed.options.get('api'), options.environment, network);
  const unavailable = (): number => {
    err(`error: NetworkUnavailable: Network "${named ?? 'testnet'}" is not available.`);
    return ExitCodes.unavailable;
  };
  // Nothing is read, saved or sent for a network puls3 is not on.
  if (network === undefined || !isDeployed(network)) return unavailable();
  if (group.name === 'studio') errorSuffix = ` (network: ${network.name})`;

  if (group.name === 'run') {
    return runLocally(group, { json: wantsJson || group.flags.has('json'), out, err, usageError, options });
  }
  if (group.name === 'whoami') {
    if (apiText === null) return unavailable();
    return whoami(group, apiText, { json: wantsJson, out, err, usageError, options, network });
  }
  if (group.name === 'keys' && action !== null) {
    return keysCommand(action, { json: wantsJson, out, err, usageError, options, network });
  }
  if (action === null) {
    return usageError(group.rest.length === 0 ? `Missing ${group.name} command.` : `Unknown ${group.name} command.`);
  }

  const call = callOf(group.name ?? '', action, options.environment);
  if (typeof call === 'string') return usageError(call);
  if (apiText === null) return unavailable();

  // Read before anything is sent: a missing or unusable file is not a server call.
  let manifest: AgentManifest | null = null;
  if (call.manifestPath !== undefined) {
    const read = await readManifest(call.manifestPath, options, err);
    if (typeof read === 'number') return read;
    manifest = read;
  }

  // A saved key (--key, or $PULS3_KEY_NAME for deploy) or, for deploy only,
  // $PULS3_SECRET_KEY. Everything is checked before anything is sent.
  let signer: Puls3Signer | undefined;
  const keyName = call.keyName ?? (call.signs ? options.environment[keyNameVariable]?.trim() || undefined : undefined);
  if (keyName !== undefined || call.signs) {
    const resolved = await signerFor(keyName, network, options, err);
    if (typeof resolved === 'number') return resolved;
    signer = resolved;
    const wallet = options.environment[walletVariable]?.trim() ?? '';
    if (wallet !== '' && wallet !== signer.publicKey()) {
      err(
        `error: WalletMismatch: the key is for ${signer.publicKey()}, but ${walletVariable} is ${wallet}. ` +
          `Use the key of ${wallet}, or set ${walletVariable} to ${signer.publicKey()}. Nothing was sent.`,
      );
      return ExitCodes.noSession;
    }
  }

  if (!isServerUrl(apiText)) return usageError(`The API URL must be an absolute http or https URL: ${apiText}`);

  if (call.publishes !== undefined && network.name === 'mainnet' && !action.flags.has('yes')) {
    const refused = await confirmMainnet(call.publishes, options, err);
    if (refused !== null) return refused;
  }

  // Asked before the SDK is opened, which can already send a session or a signed challenge.
  const answer = await askServerNetwork(apiText, options.fetch ?? fetch);
  if (answer.kind === 'unreachable') {
    err(`error: Unreachable: ${apiText}: ${answer.reason}`);
    return ExitCodes.unavailable;
  }
  const problem = serverNetworkProblem(answer, network);
  if (problem !== null) {
    err(
      `error: ServerNetworkMismatch: ${serverMismatch(apiText, problem, network)} No session, key or input was sent.`,
    );
    return ExitCodes.usage;
  }

  const context: FailureContext = { apiText, network };
  // The catalog is public: it opens no session, so a session cannot stop it.
  const withSession = signer === undefined && group.name !== 'catalog';
  let sdk: CliSdk;
  try {
    sdk = await options.connect(
      apiText,
      signer === undefined ? { network, withSession } : { network, signer, withSession },
    );
  } catch (e) {
    if (e instanceof TypeError) return usageError(`The API URL must be an absolute http or https URL: ${apiText}`);
    return failure(e, context, err);
  }

  // The network goes before the result. With --json it goes to stderr, as the
  // progress of a deploy does, so stdout stays one JSON document. A failure
  // prints no result, so it prints no network line either.
  let stated = false;
  const withNetwork =
    (sink: Sink): Sink =>
    (line = '') => {
      if (!stated) {
        stated = true;
        (wantsJson ? err : out)(`network      ${network.name}`);
      }
      sink(line);
    };
  try {
    return await call.run(sdk, {
      out: withNetwork(out),
      progress: withNetwork(wantsJson ? err : out),
      err,
      json: wantsJson,
      manifest,
      network,
    });
  } catch (e) {
    return failure(e, context, err);
  }
}

function groupAction(group: ParsedLevel, action: ParsedLevel | null): string {
  return action === null ? `${group.name}` : `${group.name} ${action.name}`;
}

/** The `--network` given before or after the command, or a [UsageError] when the two differ. */
function namedNetwork(...levels: (ParsedLevel | null)[]): string | undefined | UsageError {
  const names = new Set<string>();
  for (const level of levels) {
    const value = level?.options.get('network');
    if (value !== undefined) names.add(value.trim());
  }
  if (names.size > 1) return new UsageError('--network is given twice with different values.');
  const [name] = names;
  return name;
}

function serverMismatch(apiText: string, problem: string, network: CliNetwork): string {
  return `the server at ${apiText} ${problem}, and this command is for ${network.name}. Check --network, --api and ${apiUrlVariable}.`;
}

/** Asks before publishing [draftId] on mainnet. Null to go on, else the exit code. */
async function confirmMainnet(draftId: number, options: RunOptions, err: Sink): Promise<number | null> {
  if (options.confirm === undefined) {
    err(
      `error: ConfirmationRequired: publishing on mainnet asks for confirmation, and there is no terminal to ask in. ` +
        'Pass --yes to publish without the question. Nothing was sent.',
    );
    return ExitCodes.usage;
  }
  err(`Draft ${draftId} will be published on mainnet, where hires are paid with real USDC.`);
  err('Try the agent on testnet first if you have not. Drafts are not copied between networks.');
  if (await options.confirm(`Publish draft ${draftId} on mainnet? [y/N] `)) return null;
  err('error: Declined: the draft was not published. Nothing was sent.');
  return ExitCodes.declined;
}

interface FailureContext {
  apiText: string;
  network: CliNetwork;
}

/** Maps an error to its exit code and one `error:` line; an unknown one is `Internal`. */
function failure(e: unknown, context: FailureContext, err: Sink): number {
  const { apiText, network } = context;
  if (e instanceof SessionRequired) {
    err(
      `error: SessionRequired: ${e.operation} needs a wallet session. ` +
        `None is saved for ${network.name} on this server, and a session of another network is not used. ` +
        `Copy a session for the CLI from the ${network.name} app and set ${network.refreshTokenVariable}.`,
    );
    return ExitCodes.noSession;
  }
  if (e instanceof SessionOfAnotherNetwork) {
    err(
      `error: SessionOfAnotherNetwork: ${network.refreshTokenVariable} holds a session already used on another network or server, ` +
        `or saved by an earlier version of the CLI, so it is not used on ${network.name} at ${apiText}. Copy a new session from the ${network.name} app. Nothing was sent.`,
    );
    return ExitCodes.noSession;
  }
  if (e instanceof Puls3ApiError) {
    err(`error: ${e.code}: ${e.message}`);
    return e.code === 'AgentCatalogUnavailable' ? ExitCodes.unavailable : ExitCodes.serverError;
  }
  if (e instanceof Puls3HttpError) {
    if (e.status === 401) {
      err(
        `error: Unauthorized: the server refused the wallet session on ${network.name}. ` +
          `Copy a new CLI session from the ${network.name} app.`,
      );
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
  /** What happens before the result: stderr with `--json`, else stdout. */
  progress: Sink;
  err: Sink;
  json: boolean;
  manifest: AgentManifest | null;
  network: CliNetwork;
}

interface Call {
  run: (sdk: CliSdk, context: CallContext) => Promise<number>;
  /** Read and checked before the SDK is opened. */
  manifestPath?: string;
  /** Whether the command signs (`studio deploy`). */
  signs?: boolean;
  /** The draft the command publishes: on mainnet it asks first. */
  publishes?: number;
  /** A saved key to sign in with (`--key`), instead of the app session. */
  keyName?: string;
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
        ...withKey(option('key')),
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
        ...withKey(option('key')),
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
        ...withKey(option('key')),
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
        ...withKey(option('key')),
        run: async (sdk, c) => {
          // The revision comes from the builder, not from a read just before
          // saving: an edit made in the app since they looked is a newer
          // revision, so the server answers DraftVersionConflict instead of
          // overwriting it. The read only checks that the file does not drop
          // a subcontract that revision has; at any other revision the save
          // is refused anyway.
          const manifest = c.manifest!;
          if (!manifest.subcontractStated) {
            const current = await sdk.getDraft(draftId);
            const kept = current.manifest.subcontract;
            if (current.revision === revision && kept) {
              c.err(
                `error: SubcontractDropped: revision ${revision} of draft ${draftId} subcontracts ` +
                  `(max_children ${kept.maxChildren}, suggested_reserve ${kept.suggestedReserve}) and the file has no subcontract. ` +
                  'Add it to the file to keep it, or set "subcontract": null to remove it. ' +
                  'Nothing was saved.',
              );
              return ExitCodes.invalidData;
            }
          }
          const saved = await sdk.saveDraft(draftOf(manifest), { draftId, revision });
          printSavedDraft(c.out, saved, 'Saved', c.json);
          return ExitCodes.ok;
        },
      };
    }

    case 'studio deploy': {
      if (rest.length > 0) return '`studio deploy` takes only --draft, --key, --network and --yes.';
      const draftId = positiveId([option('draft') ?? '']);
      if (draftId === null) return '`studio deploy` needs --draft <id>, 1 or more.';
      return {
        signs: true,
        publishes: draftId,
        ...withKey(option('key')),
        run: async (sdk, c) => {
          const transactions: string[] = [];
          let last = '';
          // The hash of the register_full the server prepared, held until a
          // later state shows it was submitted. The SDK reports a preparation
          // before it checks its expiry, and replaces an expired one without
          // signing it, so a hash is listed only once the deploy moved past
          // the signature it was waiting for.
          let pending: string | null = null;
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
                c.progress(`state        ${s.state}`);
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

/** `{keyName}` for a non-blank `--key`, else nothing. */
function withKey(name: string | undefined): { keyName?: string } {
  const trimmed = name?.trim() ?? '';
  return trimmed === '' ? {} : { keyName: trimmed };
}

function keyStoreOf(options: RunOptions): KeyStore {
  return options.keys ?? fileKeyStore(keysDirectory(options.environment));
}

/** How `keys create` is told the network: `--testnet` is its short form there. */
function networkFlag(network: CliNetwork): string {
  return network.name === 'testnet' ? '--testnet' : `--network ${network.name}`;
}

/** What a value pasted as a secret key really is, as an error line that says what to do. */
function notAKey(value: string, source: string, network: CliNetwork): string {
  const create = `\`puls3 keys create ${networkFlag(network)}\``;
  switch (classifySecret(value)) {
    case 'session':
      return (
        `error: InvalidSecretKey: ${source} holds a CLI session from the app (sajrt:…), not a secret key. ` +
        `The secret key starts with S; create one with ${create}. Nothing was sent.`
      );
    case 'publicKey':
      return (
        `error: InvalidSecretKey: ${source} holds a public address (${shortAddress(value.trim())}), not a secret key. ` +
        `The secret key starts with S; create one with ${create}. Nothing was sent.`
      );
    default:
      return `error: InvalidSecretKey: ${source} is not a valid S... key. Nothing was sent.`;
  }
}

/**
 * The signer of the saved key [keyName], or of `$PULS3_SECRET_KEY` when no
 * name is given; or the exit code after one error line. A key belongs to one
 * network and is refused on the other (ADR-0017 D2). Never prints the secret.
 */
async function signerFor(
  keyName: string | undefined,
  network: CliNetwork,
  options: RunOptions,
  err: Sink,
): Promise<Puls3Signer | number> {
  const factory = options.signerOf ?? defaultSigner;
  if (keyName !== undefined) {
    if (!isKeyName(keyName)) {
      err(`error: Usage: --key takes a key name (lowercase letters, digits and dashes): ${keyName}`);
      return ExitCodes.usage;
    }
    let key: SavedKey | null;
    try {
      key = await keyStoreOf(options).read(keyName);
    } catch (e) {
      err(`error: SessionFile: the key ${keyName} cannot be read: ${reason(e)}`);
      return ExitCodes.sessionFile;
    }
    if (key === null) {
      err(
        `error: KeyNotFound: no saved key named ${keyName}. See \`puls3 keys list\`, or create it with \`puls3 keys create ${networkFlag(network)} --name ${keyName}\`.`,
      );
      return ExitCodes.missingCredential;
    }
    if (key.network !== network.name) {
      err(
        `error: KeyNetworkMismatch: the saved key ${keyName} is for ${key.network}, and this command is for ${network.name}. ` +
          `Use a key of ${network.name}, or pass --network ${key.network}. Nothing was sent.`,
      );
      return ExitCodes.missingCredential;
    }
    try {
      return factory(key.secretKey, network.keyNetwork);
    } catch {
      err(`error: InvalidSecretKey: the saved key ${keyName} is not a valid S... key. Nothing was sent.`);
      return ExitCodes.missingCredential;
    }
  }
  const secret = options.environment[secretKeyVariable]?.trim() ?? '';
  if (secret === '') {
    err(
      `error: MissingSecretKey: studio deploy signs with your wallet key: pass --key <name> (see \`puls3 keys create\`) ` +
        `or set ${secretKeyVariable} (see docs/infra/secrets.md). Nothing was sent.`,
    );
    return ExitCodes.missingCredential;
  }
  const keyNetwork = options.environment[keyNetworkVariable]?.trim() || 'testnet';
  // `mainnet` is how the MCP server names it (#619).
  if ((keyNetwork === 'mainnet' ? 'public' : keyNetwork) !== network.keyNetwork) {
    // The value is not printed: a secret may have been pasted there by mistake.
    err(
      `error: KeyNetworkMismatch: ${secretKeyVariable} is not a ${network.name} key. ` +
        `It counts as a testnet key unless ${keyNetworkVariable} says \`public\`; ` +
        `for this command ${keyNetworkVariable} must be \`${network.keyNetwork}\`. Nothing was sent.`,
    );
    return ExitCodes.missingCredential;
  }
  try {
    return factory(secret, network.keyNetwork);
  } catch {
    err(notAKey(secret, secretKeyVariable, network));
    return ExitCodes.missingCredential;
  }
}

interface LocalContext {
  json: boolean;
  out: Sink;
  err: Sink;
  usageError: (message: string) => number;
  options: RunOptions;
  network: CliNetwork;
}

/** `puls3 keys create | list | remove`: local, no server. */
async function keysCommand(action: ParsedLevel, c: LocalContext): Promise<number> {
  const store = keyStoreOf(c.options);
  const ioError = (e: unknown): number => {
    c.err(`error: SessionFile: the keys in ${store.location} cannot be read or written: ${reason(e)}`);
    return ExitCodes.sessionFile;
  };
  switch (action.name) {
    case 'create': {
      if (action.rest.length > 0) return c.usageError('`keys create` takes only --network, --testnet and --name.');
      const network = c.network.name;
      if (action.flags.has('testnet') && network !== 'testnet') {
        return c.usageError(`--testnet and --network ${network} contradict each other.`);
      }
      const name = (action.options.get('name') ?? network).trim();
      if (!isKeyName(name)) return c.usageError(`--name takes lowercase letters, digits and dashes, up to 32: ${name}`);
      const secretKey = (c.options.newSecret ?? newSecretSeed)();
      let publicKey: string;
      try {
        publicKey = (c.options.signerOf ?? defaultSigner)(secretKey, c.network.keyNetwork).publicKey();
      } catch {
        c.err('error: Internal: the new key is not valid; nothing was saved.');
        return ExitCodes.internal;
      }
      let file: string;
      try {
        file = await store.create({
          name,
          network,
          publicKey,
          secretKey,
          createdAt: new Date().toISOString(),
        });
      } catch (e) {
        if (e instanceof KeyExists) {
          c.err(
            `error: KeyExists: a key named ${name} already exists. Use it with --key ${name}, or pick another --name.`,
          );
          return ExitCodes.usage;
        }
        return ioError(e);
      }
      const isTestnet = network === 'testnet';
      let funded = isTestnet;
      try {
        if (isTestnet) await fundWithFriendbot(publicKey, c.options.fetch ?? fetch);
      } catch (e) {
        funded = false;
        c.err(
          `warning: Friendbot did not fund ${publicKey}: ${reason(e)}. The key is saved; fund it at https://lab.stellar.org.`,
        );
      }
      if (c.json) {
        c.out(JSON.stringify({ name, network, publicKey, file, funded }));
      } else {
        c.out(`Created key ${name} for ${network}.`);
        c.out(`public address  ${publicKey}`);
        c.out(`saved in        ${file} (only you can read it; the secret is never printed)`);
        const unfunded = isTestnet
          ? 'no, see the warning above'
          : 'no: send XLM to the public address before you use it';
        c.out(`funded          ${funded ? 'yes, 10,000 XLM from Friendbot' : unfunded}`);
        c.out();
        const option = isTestnet ? '' : ` --network ${network}`;
        c.out(`Next: puls3 studio create --manifest <file.json> --key ${name}${option}`);
      }
      return funded || !isTestnet ? ExitCodes.ok : ExitCodes.unavailable;
    }
    case 'list': {
      if (action.rest.length > 0) return c.usageError('`keys list` takes no argument.');
      let keys: SavedKey[];
      try {
        keys = await store.list();
      } catch (e) {
        return ioError(e);
      }
      if (c.json) {
        c.out(
          JSON.stringify(
            keys.map((k) => ({ name: k.name, network: k.network, publicKey: k.publicKey, createdAt: k.createdAt })),
          ),
        );
        return ExitCodes.ok;
      }
      c.out(`${keys.length} ${keys.length === 1 ? 'key' : 'keys'} in ${store.location}`);
      for (const k of keys) c.out(`${k.name.padEnd(16)} ${k.network.padEnd(8)} ${k.publicKey}`);
      return ExitCodes.ok;
    }
    case 'remove': {
      if (action.rest.length !== 1) return c.usageError('`keys remove` takes one key name.');
      const name = action.rest[0]!.trim();
      if (!isKeyName(name)) return c.usageError(`not a key name: ${name}`);
      let removed: boolean;
      // Only names the network below: a key that cannot be read can still be removed.
      const key = await store.read(name).catch(() => null);
      try {
        removed = await store.remove(name);
      } catch (e) {
        return ioError(e);
      }
      if (!removed) {
        c.err(`error: KeyNotFound: no saved key named ${name}.`);
        return ExitCodes.missingCredential;
      }
      if (c.json) c.out(JSON.stringify({ name, removed: true }));
      else
        c.out(
          `Removed key ${name}. Its account stays on ${key?.network ?? 'its network'}; only this machine forgets the key.`,
        );
      return ExitCodes.ok;
    }
  }
  return c.usageError('Unknown keys command.');
}

/**
 * `puls3 whoami`: which wallet the session and the key act for, whether they
 * match, and the key's XLM. It sends no transaction and changes
 * nothing on the server.
 *
 * It checks the sign-in the Studio commands would use. With a key (`--key`,
 * `$PULS3_KEY_NAME` or `$PULS3_SECRET_KEY`), that is a sign-in with the key:
 * the key signs only the SEP-10 challenge, which the SDK first checks is for
 * the chosen network, and nothing is written. Without a key, it is the app
 * session, whose check may refresh the saved session file. The server does
 * not name an app session's wallet, so that wallet is the one declared in
 * `$PULS3_WALLET`.
 */
async function whoami(group: ParsedLevel, apiText: string, c: LocalContext): Promise<number> {
  if (group.rest.length > 0) return c.usageError('`whoami` takes only --key and --network.');
  if (!isServerUrl(apiText)) return c.usageError(`The API URL must be an absolute http or https URL: ${apiText}`);
  const network = c.network;
  const env = c.options.environment;
  const keyName = withKey(group.options.get('key')).keyName ?? (env[keyNameVariable]?.trim() || undefined);
  const secret = env[secretKeyVariable]?.trim() ?? '';

  // The key: a saved one, or $PULS3_SECRET_KEY.
  let signer: Puls3Signer | null = null;
  let keySource = 'none';
  if (keyName !== undefined || secret !== '') {
    const resolved = await signerFor(keyName, network, c.options, c.err);
    if (typeof resolved === 'number') return resolved;
    signer = resolved;
    keySource = keyName !== undefined ? `saved key ${keyName}` : secretKeyVariable;
  }
  const keyWallet = signer?.publicKey() ?? null;

  // The sign-in the Studio commands would use: the key's when there is one
  // (writes nothing), else the app session (may refresh its saved file).
  const sessionKind = signer === null ? 'app session' : 'key sign-in';
  let session: string;
  const answer = await askServerNetwork(apiText, c.options.fetch ?? fetch);
  const problem = answer.kind === 'unreachable' ? null : serverNetworkProblem(answer, network);
  try {
    if (answer.kind === 'unreachable') session = `not checked: ${answer.reason}`;
    else if (problem !== null) session = `refused: ${serverMismatch(apiText, problem, network)}`;
    else {
      const sdk = await c.options.connect(
        apiText,
        signer === null ? { network, withSession: true } : { network, signer, withSession: false },
      );
      await sdk.listDrafts();
      session = 'works';
    }
  } catch (e) {
    if (e instanceof SessionRequired)
      session = `none: copy one in the app (${network.name}) and set ${network.refreshTokenVariable}`;
    else if (e instanceof SessionOfAnotherNetwork)
      session = `refused: ${network.refreshTokenVariable} holds a session of another network or server; copy a new one`;
    else if (e instanceof Puls3HttpError && e.status === 401)
      session = 'refused: it ended or was revoked; copy a new one';
    else if (e instanceof SigningRefused && e.rule === 'network') {
      session = `refused: the server at ${apiText} is not on Stellar ${network.name}, so the key did not sign in`;
    } else if (e instanceof SigningRefused) session = `refused: ${e.message}`;
    else if (e instanceof TypeError)
      return c.usageError(`The API URL must be an absolute http or https URL: ${apiText}`);
    else session = `not checked: ${reason(e)}`;
  }

  const declared = env[walletVariable]?.trim() ?? '';
  const match = keyWallet === null || declared === '' ? null : keyWallet === declared;

  // The XLM of the key's account, else of the declared wallet.
  const account = keyWallet ?? (declared === '' ? null : declared);
  let xlm: string | null = null;
  let xlmNote = '';
  if (account !== null) {
    try {
      xlm = await xlmBalance(account, network.horizon, c.options.fetch ?? fetch);
      if (xlm === null) {
        const fund = network.name === 'testnet' ? 'fund it with Friendbot' : 'send XLM to it';
        xlmNote = `the account does not exist on ${network.name} yet: ${fund}`;
      }
    } catch (e) {
      xlmNote = `not read: ${reason(e)}`;
    }
  }

  if (c.json) {
    c.out(
      JSON.stringify({
        network: network.name,
        sessionKind,
        session,
        sessionWallet: declared === '' ? null : declared,
        key: keySource,
        keyWallet,
        match,
        [`${network.name}Xlm`]: xlm,
      }),
    );
  } else {
    c.out(`network         ${network.name}`);
    c.out(`${sessionKind.padEnd(15)} ${session}`);
    c.out(
      `session wallet  ${declared === '' ? `not declared (set ${walletVariable} to compare)` : `${declared} (${walletVariable})`}`,
    );
    c.out(`key             ${keyWallet === null ? 'none' : `${keyWallet} (${keySource})`}`);
    c.out(
      `match           ${match === null ? '-' : match ? 'yes' : 'NO: the key and the session are for different wallets'}`,
    );
    if (account !== null) c.out(`${network.name} XLM     ${xlm ?? xlmNote}`);
  }
  if (match === false) {
    c.err(`error: WalletMismatch: the key is for ${keyWallet}, but ${walletVariable} is ${declared}.`);
    return ExitCodes.noSession;
  }
  return ExitCodes.ok;
}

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
    subcontract:
      manifest.subcontract === null
        ? null
        : { maxChildren: manifest.subcontract.maxChildren, suggestedReserve: manifest.subcontract.suggestedReserve },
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
  out(`passphrase   ${prepared.networkPassphrase}`);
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
  const left =
    run.remainingDailyRuns === 1 ? '1 test run left today' : `${run.remainingDailyRuns} test runs left today`;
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
  out(
    `Next: puls3 studio test-run --draft ${draft.draftId} --input <text>, then puls3 studio deploy --draft ${draft.draftId}.`,
  );
}

function printDeployed(
  out: Sink,
  draftId: number,
  session: DeploySession,
  transactions: string[],
  json: boolean,
): void {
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
    if (missing.length === 0)
      return fail('UnsupportedProvider', `puls3 run cannot call ${provider}`, ExitCodes.invalidData);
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
