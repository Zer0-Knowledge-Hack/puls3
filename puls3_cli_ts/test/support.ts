import type {
  AgentHireStarted,
  AgentManifestDraft,
  AgentSummary,
  DeploySession,
  HireDetail,
  PreparedTransaction,
  Puls3Signer,
  StudioDraft,
  TestRunResult,
} from '@puls3_org/sdk';

import { cliNetworks, type CliNetwork, type NetworkName } from '../src/networks.js';
import { runPuls3, type CliSdk, type RunOptions } from '../src/cli.js';
import { KeyExists, type KeyStore, type SavedKey } from '../src/keys.js';

/** A key store in memory, as `fileKeyStore` behaves: an existing name is never overwritten. */
export class MemoryKeyStore implements KeyStore {
  readonly location = '/home/x/.config/puls3/keys';
  readonly keys = new Map<string, SavedKey>();
  async read(name: string): Promise<SavedKey | null> {
    return this.keys.get(name) ?? null;
  }
  async create(key: SavedKey): Promise<string> {
    if (this.keys.has(key.name)) throw new KeyExists(`a key named ${key.name} already exists`);
    this.keys.set(key.name, key);
    return `${this.location}/${key.name}.json`;
  }
  async list(): Promise<SavedKey[]> {
    return [...this.keys.values()].sort((a, b) => a.name.localeCompare(b.name));
  }
  async remove(name: string): Promise<boolean> {
    return this.keys.delete(name);
  }
}

export const wallet = 'GABKNX5HWXUYTWF6ORIKYO2NHTAPJ67OIF46TPP2IEMVGWXGBQXIHF5H';
export const otherWallet = 'GBY33NK3HMKQUKHL7YSCJ2W5JMJ62MEVKEJTRUWNQXBQIFLUVZY6TJ4R';

export function agent(id: string, registryId: number, price = 5_000_000): AgentSummary {
  return {
    id,
    registryId,
    name: `Agent ${id}`,
    description: 'Summarizes text.',
    skills: ['summarize', 'translate'],
    priceUsdcStroops: price,
    wallet: null,
    model: 'llama-3.1-8b',
    rating: 4.5,
    paidHireCount: 3,
    hireable: true,
  };
}

export function prepared(purpose: string, transaction: string | null = null): PreparedTransaction {
  return {
    preparationId: 'prep-1',
    purpose,
    signer: wallet,
    networkPassphrase: 'Test SDF Network ; September 2015',
    unsignedTransactionXdr: 'AAAAunsigned',
    authorizationEntryXdr: null,
    transaction,
    signatureExpirationLedger: null,
    expiresAt: new Date(Date.UTC(2026, 10, 11, 12)),
  };
}

export function draft(draftId: number, revision = 1, overrides: Partial<StudioDraft> = {}): StudioDraft {
  return {
    draftId,
    manifest: {
      name: 'Soroban Pre-Audit',
      description: null,
      skills: null,
      model: null,
      systemPrompt: null,
      inputType: null,
      inputMaxChars: null,
      outputType: null,
      outputMaxChars: null,
      price: null,
    },
    revision,
    deployState: 'draft',
    liveVersion: null,
    agentId: null,
    retryFromStep: null,
    ...overrides,
  };
}

/** A fake SDK that records every call and answers from fixed data, or throws [error]. */
export class FakeSdk implements CliSdk {
  readonly calls: string[] = [];
  agents: AgentSummary[] = [];
  error: unknown = null;
  result: string | null = 'a summary';
  drafts: StudioDraft[] = [draft(12, 3)];
  saved: { draft: Partial<AgentManifestDraft>; options: unknown }[] = [];
  deployStates: DeploySession[] = [];

  #fail(): void {
    if (this.error !== null) throw this.error;
  }

  async listAgents(): Promise<AgentSummary[]> {
    this.calls.push('listAgents');
    this.#fail();
    return this.agents;
  }

  async getAgent(id: string): Promise<AgentSummary | null> {
    this.calls.push(`getAgent ${id}`);
    this.#fail();
    return this.agents.find((a) => a.id === id) ?? null;
  }

  async getHire(hireId: number, consumer: string): Promise<HireDetail> {
    this.calls.push(`getHire ${hireId} ${consumer}`);
    this.#fail();
    return {
      hire: {
        id: hireId,
        agentId: 7,
        consumer,
        price: 5_000_000,
        manifestVersion: 1,
        status: 'submitted',
        paymentTransaction: null,
        runtimeStatus: null,
        failureReason: null,
        rejectedFrom: null,
        feedbackReference: null,
        subcontractReserve: 0,
        allowRelatedParty: false,
        parentHireId: null,
      },
      agent: agent('agt-001', 7),
      input: 'summarise this',
      result: this.result,
      payment: null,
      jobId: 34,
      expiresAt: null,
      approvalDeadline: new Date(Date.UTC(2026, 10, 12)),
      runFinished: true,
      submitErrorCode: null,
      rejectReason: null,
      escrowSubmission: null,
      feedbackSubmission: null,
      feedbackScore: null,
      paymentExplorerUrl: null,
    };
  }

  async prepareComplete(hireId: number): Promise<PreparedTransaction> {
    this.calls.push(`prepareComplete ${hireId}`);
    this.#fail();
    return prepared('complete');
  }

  async prepareReject(hireId: number, reason: string): Promise<PreparedTransaction> {
    this.calls.push(`prepareReject ${hireId} ${reason}`);
    this.#fail();
    return prepared('reject');
  }

  async testRun(draftId: number, input: string): Promise<TestRunResult> {
    this.calls.push(`testRun ${draftId} ${input}`);
    this.#fail();
    return { output: `model says: ${input}`, remainingDailyRuns: 1 };
  }

  async hireAgentAs(hiringAgentId: number, agentId: number, input: string, budget: number): Promise<AgentHireStarted> {
    this.calls.push(`hireAgentAs ${hiringAgentId} ${agentId} ${input} ${budget}`);
    this.#fail();
    return { hireId: 41, hiringWallet: wallet, state: 'funded' };
  }

  async listDrafts(): Promise<StudioDraft[]> {
    this.calls.push('listDrafts');
    this.#fail();
    return this.drafts;
  }

  async getDraft(draftId: number): Promise<StudioDraft> {
    this.calls.push(`getDraft ${draftId}`);
    this.#fail();
    return this.drafts.find((d) => d.draftId === draftId) ?? draft(draftId);
  }

  async saveDraft(
    manifest: Partial<AgentManifestDraft>,
    options: { draftId?: number; revision?: number; overwrite?: boolean } = {},
  ): Promise<StudioDraft> {
    this.calls.push(`saveDraft ${JSON.stringify(options)}`);
    this.#fail();
    this.saved.push({ draft: manifest, options });
    const id = options.draftId ?? 31;
    return draft(id, (options.revision ?? 0) + 1, { manifest: { ...draft(id).manifest, name: manifest.name ?? null } });
  }

  async deploy(draftId: number, options: { onState?: (session: DeploySession) => void } = {}): Promise<DeploySession> {
    this.calls.push(`deploy ${draftId}`);
    this.#fail();
    let last: DeploySession | null = null;
    for (const state of this.deployStates) {
      options.onState?.(state);
      last = state;
    }
    return last ?? session('active');
  }
}

export function session(state: string, overrides: Partial<DeploySession> = {}): DeploySession {
  return {
    state,
    preparation: null,
    agentId: state === 'active' ? 44 : null,
    agentWallet: state === 'active' ? otherWallet : null,
    failureCode: null,
    retryFromStep: null,
    ...overrides,
  };
}

/** A signer that never signs: the fake SDK does not ask it to. */
export function fakeSigner(publicKey = wallet): Puls3Signer {
  return {
    publicKey: () => publicKey,
    signTransaction: async () => {
      throw new Error('the fake signer does not sign');
    },
    signAuthEntry: async () => {
      throw new Error('the fake signer does not sign');
    },
  };
}

export interface Ran {
  code: number;
  out: string;
  err: string;
  connected: { apiUrl: string; signer: boolean }[];
  /** Whether each connection opened the wallet session. */
  sessions: boolean[];
  /** The network of each connection. */
  networks: NetworkName[];
  /** The `health/check` calls, kept apart from [requests]. */
  health: string[];
  /** The questions asked at the terminal. */
  asked: string[];
  requests: { url: string; init: RequestInit }[];
}

export interface PulsOptions {
  sdk?: FakeSdk;
  environment?: Record<string, string>;
  files?: Record<string, string>;
  stdin?: string;
  connectError?: unknown;
  /** Thrown when the command opens the wallet session. */
  sessionError?: unknown;
  respond?: (url: string, init: RequestInit) => Response | Promise<Response>;
  fetchError?: unknown;
  signerOf?: RunOptions['signerOf'];
  keys?: KeyStore;
  newSecret?: () => string;
  /** What `health/check` answers; testnet when left out, no network when null. */
  serverPassphrase?: string | null;
  /** Answers `health/check` itself. */
  healthRespond?: () => Response;
  networks?: Record<NetworkName, CliNetwork>;
  /** The answer at the terminal. Left out, there is no terminal. */
  answer?: boolean;
}

/** The networks once puls3 is on mainnet: a server, and contracts in the SDK. */
export const withMainnet: Record<NetworkName, CliNetwork> = {
  testnet: cliNetworks.testnet,
  mainnet: {
    ...cliNetworks.mainnet,
    apiUrl: 'https://mainnet.puls3.test/',
    sdk: {
      ...cliNetworks.mainnet.sdk,
      escrow: 'CESCROW',
      identityRegistry: 'CIDENTITY',
      reputationRegistry: 'CREPUTATION',
      usdc: 'CUSDC',
    },
  },
};

/** Options of a run against a mainnet server. */
export const onMainnet = { networks: withMainnet, serverPassphrase: cliNetworks.mainnet.sdk.passphrase };

/** Runs `puls3` with [args] against fakes, capturing everything. */
export async function puls3(args: string[], options: PulsOptions = {}): Promise<Ran> {
  let out = '';
  let err = '';
  const connected: Ran['connected'] = [];
  const sessions: Ran['sessions'] = [];
  const requests: Ran['requests'] = [];
  const networks: NetworkName[] = [];
  const health: string[] = [];
  const asked: string[] = [];
  const sdk = options.sdk ?? new FakeSdk();
  const code = await runPuls3(args, {
    connect: (apiUrl, { network, signer, withSession }) => {
      connected.push({ apiUrl, signer: signer !== undefined });
      sessions.push(withSession);
      networks.push(network.name);
      if (options.sessionError !== undefined && withSession) throw options.sessionError;
      if (options.connectError !== undefined) throw options.connectError;
      if (!/^https?:\/\/[^/]/.test(apiUrl)) throw new TypeError('not an absolute http(s) URL');
      return sdk;
    },
    signerOf: options.signerOf ?? ((secret) => fakeSigner(secret === 'SBADKEY' ? otherWallet : wallet)),
    environment: options.environment ?? {},
    out: (text) => {
      out += text;
    },
    err: (text) => {
      err += text;
    },
    fetch: (async (url: string | URL | Request, init?: RequestInit) => {
      const target = typeof url === 'string' ? url : url instanceof URL ? url.toString() : url.url;
      if (target.endsWith('/health/check')) {
        health.push(target);
        if (options.healthRespond !== undefined) return options.healthRespond();
        const { serverPassphrase = cliNetworks.testnet.sdk.passphrase } = options;
        return Response.json({ version: '1.0.0', networkPassphrase: serverPassphrase });
      }
      requests.push({ url: target, init: init ?? {} });
      if (options.fetchError !== undefined) throw options.fetchError;
      return (options.respond ?? (() => workersAiOk('ok')))(target, init ?? {});
    }) as typeof fetch,
    readFile: async (path) => {
      const text = options.files?.[path];
      if (text === undefined) {
        throw Object.assign(new Error(`ENOENT: no such file or directory, open '${path}'`), { code: 'ENOENT', path });
      }
      return text;
    },
    readStdin: async () => options.stdin ?? '',
    keys: options.keys ?? new MemoryKeyStore(),
    ...(options.newSecret === undefined ? {} : { newSecret: options.newSecret }),
    ...(options.networks === undefined ? {} : { networks: options.networks }),
    ...(options.answer === undefined
      ? {}
      : {
          confirm: async (question: string) => {
            asked.push(question);
            return options.answer!;
          },
        }),
  });
  return { code, out, err, connected, sessions, networks, requests, health, asked };
}

export function workersAiOk(text: string): Response {
  return new Response(JSON.stringify({ success: true, result: { response: text }, errors: [] }), {
    status: 200,
    headers: { 'content-type': 'application/json' },
  });
}

export function anthropicOk(text: string, stop = 'end_turn'): Response {
  return new Response(JSON.stringify({ content: [{ type: 'text', text }], stop_reason: stop }), {
    status: 200,
    headers: { 'content-type': 'application/json' },
  });
}

/** A deployable manifest document, as the Dart tests use. */
export function manifest(
  options: {
    provider?: string;
    modelId?: string;
    inputMaxChars?: number;
    outputMaxChars?: number;
    overrides?: Record<string, unknown>;
  } = {},
): Record<string, unknown> {
  return {
    name: 'Soroban Pre-Audit',
    description: 'Reviews a Soroban contract before an audit.',
    skills: [
      {
        id: 'soroban-security-review',
        name: 'Soroban security review',
        description: 'Finds security issues.',
        tags: ['soroban'],
      },
      { id: 'auth-check', name: 'Authorization check', description: 'Checks require_auth.', tags: [] },
    ],
    model: {
      provider: options.provider ?? 'workers-ai',
      id: options.modelId ?? '@cf/meta/llama-3.3-70b-instruct-fp8-fast',
    },
    system_prompt: 'You are a Soroban security reviewer. Find the bugs.',
    input: { type: 'text', max_chars: options.inputMaxChars ?? 8000 },
    output: { type: 'markdown', max_chars: options.outputMaxChars ?? 6000 },
    price: { asset: 'USDC', amount: 5_000_000 },
    ...(options.overrides ?? {}),
  };
}

export const cloudflare = { CLOUDFLARE_ACCOUNT_ID: 'acct123', CLOUDFLARE_API_TOKEN: 'cf-secret-token' };
export const anthropic = { ANTHROPIC_API_KEY: 'sk-ant-secret' };
export const api = { PULS3_API_URL: 'https://api.puls3.test/' };
