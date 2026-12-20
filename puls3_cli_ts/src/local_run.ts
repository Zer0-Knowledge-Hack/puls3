/**
 * `puls3 run`: one call to the agent's model with the builder's own
 * credential, ported from the Dart CLI's `local_run.dart`. It mirrors the
 * server runtimes (`WorkersAiRuntime`, `AnthropicRuntime`): same endpoints,
 * same token ceilings. It never opens the puls3 server and never sends a
 * transaction.
 */
import { codePoints, type AgentManifest } from './manifest.js';

/** The environment variables `puls3 run` reads credentials from. */
export const credentialVariables = Object.freeze({
  cloudflareAccountId: 'CLOUDFLARE_ACCOUNT_ID',
  cloudflareApiToken: 'CLOUDFLARE_API_TOKEN',
  anthropicApiKey: 'ANTHROPIC_API_KEY',
});

/** The longest one local run may take, as the server runtime's default. */
export const localRunTimeoutMs = 120_000;

export const workersAiMaxTokensCeiling = 4096;
export const anthropicMaxTokensCeiling = 16_000;
export const anthropicThinkingHeadroom = 4000;
const anthropicMessagesUrl = 'https://api.anthropic.com/v1/messages';
const anthropicFallbackModels = new Set(['claude-fable-5-1', 'claude-opus-5-5', 'claude-opus-5', 'claude-sonnet-5-5']);

/** Why a local run produced no output. [message] never holds a credential, a prompt or a provider message. */
export class LocalRunFailure extends Error {
  override readonly name = 'LocalRunFailure';

  constructor(
    readonly code: string,
    message: string,
    /** Whether no answer came from the provider (network or timeout). */
    readonly unreachable = false,
  ) {
    super(message);
  }
}

export type Credential =
  { kind: 'workers-ai'; accountId: string; apiToken: string } | { kind: 'anthropic'; apiKey: string };

/**
 * The builder's credential for [provider] from [environment], or the
 * variables still to set. An unsupported provider has no credential and
 * nothing to set.
 */
export function readCredential(
  provider: string,
  environment: Readonly<Record<string, string | undefined>>,
): { credential: Credential | null; missing: string[] } {
  const value = (name: string): string | null => {
    const text = environment[name]?.trim() ?? '';
    return text === '' ? null : text;
  };
  switch (provider) {
    case 'workers-ai': {
      const accountId = value(credentialVariables.cloudflareAccountId);
      const apiToken = value(credentialVariables.cloudflareApiToken);
      if (accountId === null || apiToken === null) {
        return {
          credential: null,
          missing: [
            ...(accountId === null ? [credentialVariables.cloudflareAccountId] : []),
            ...(apiToken === null ? [credentialVariables.cloudflareApiToken] : []),
          ],
        };
      }
      return { credential: { kind: 'workers-ai', accountId, apiToken }, missing: [] };
    }
    case 'anthropic': {
      const apiKey = value(credentialVariables.anthropicApiKey);
      if (apiKey === null) return { credential: null, missing: [credentialVariables.anthropicApiKey] };
      return { credential: { kind: 'anthropic', apiKey }, missing: [] };
    }
    default:
      return { credential: null, missing: [] };
  }
}

interface ProviderRequest {
  url: string;
  headers: Record<string, string>;
  body: string;
}

/**
 * [segment] percent-encoded as an RFC 3986 path segment, as Dart's
 * `Uri(pathSegments:)` does: `@`, `:` and the sub-delimiters stay as they
 * are, so `@cf/meta/...` model ids keep their `@`.
 */
function encodeSegment(segment: string): string {
  return encodeURIComponent(segment).replace(/%(40|3A|21|24|26|27|28|29|2A|2B|2C|3B|3D)/gi, (escaped) =>
    decodeURIComponent(escaped),
  );
}

function providerError(provider: string, status: number, type: string | null): LocalRunFailure {
  return new LocalRunFailure(
    'ProviderError',
    `${provider} answered HTTP ${status}${type === null ? '' : ` (${type})`}`,
  );
}

function workersAiRequest(
  manifest: AgentManifest,
  input: string,
  credential: { accountId: string; apiToken: string },
): ProviderRequest {
  const segments = manifest.model.id.split('/');
  if (segments.some((s) => s === '' || s === '.' || s === '..')) {
    throw new LocalRunFailure('InvalidModel', 'the model id cannot be sent to workers-ai');
  }
  const path = ['client', 'v4', 'accounts', credential.accountId, 'ai', 'run', ...segments]
    .map(encodeSegment)
    .join('/');
  return {
    url: `https://api.cloudflare.com/${path}`,
    headers: { 'content-type': 'application/json', authorization: `Bearer ${credential.apiToken}` },
    body: JSON.stringify({
      messages: [
        { role: 'system', content: manifest.systemPrompt },
        { role: 'user', content: input },
      ],
      max_tokens: Math.min(workersAiMaxTokensCeiling, manifest.outputMaxChars),
    }),
  };
}

function anthropicRequest(manifest: AgentManifest, input: string, apiKey: string): ProviderRequest {
  const fallbacks = anthropicFallbackModels.has(manifest.model.id);
  return {
    url: anthropicMessagesUrl,
    headers: {
      'content-type': 'application/json',
      'x-api-key': apiKey,
      'anthropic-version': '2023-06-01',
      ...(fallbacks ? { 'anthropic-beta': 'server-side-fallback-2026-07-01' } : {}),
    },
    body: JSON.stringify({
      model: manifest.model.id,
      max_tokens: Math.min(anthropicMaxTokensCeiling, manifest.outputMaxChars + anthropicThinkingHeadroom),
      system: manifest.systemPrompt,
      messages: [{ role: 'user', content: input }],
      ...(fallbacks ? { fallbacks: 'default' } : {}),
    }),
  };
}

function decode(body: string): unknown {
  try {
    return JSON.parse(body);
  } catch {
    return null;
  }
}

function isObject(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function workersAiText(status: number, body: string): string {
  const provider = 'workers-ai';
  const errorType = (decoded: unknown): string | null => {
    const errors = isObject(decoded) ? decoded['errors'] : null;
    const first = Array.isArray(errors) && errors.length > 0 ? errors[0] : null;
    const code = isObject(first) ? first['code'] : null;
    return typeof code === 'number' && Number.isInteger(code) ? `cloudflare_${code}` : null;
  };
  const decoded = decode(body);
  if (status !== 200) throw providerError(provider, status, errorType(decoded));
  const malformed = providerError(provider, 200, 'malformed_response');
  if (!isObject(decoded)) throw malformed;
  if (decoded['success'] !== true) throw providerError(provider, 200, errorType(decoded) ?? 'unsuccessful');
  const result = decoded['result'];
  const text = isObject(result) ? result['response'] : null;
  if (typeof text !== 'string') throw malformed;
  return text;
}

function anthropicText(status: number, body: string): string {
  const provider = 'anthropic';
  const decoded = decode(body);
  if (status !== 200) {
    const error = isObject(decoded) ? decoded['error'] : null;
    const type = isObject(error) ? error['type'] : null;
    throw providerError(provider, status, typeof type === 'string' ? type : null);
  }
  const malformed = providerError(provider, 200, 'malformed_response');
  if (!isObject(decoded)) throw malformed;
  const content = decoded['content'];
  if (!Array.isArray(content)) throw malformed;
  switch (decoded['stop_reason']) {
    case 'end_turn':
    case 'stop_sequence':
      break;
    case 'refusal':
      throw new LocalRunFailure('Refused', 'the model declined the task');
    case 'max_tokens':
      throw new LocalRunFailure('OutputTruncated', 'the model stopped at its token limit');
    default:
      throw providerError(provider, 200, 'unexpected_stop_reason');
  }
  let text = '';
  for (const block of content) {
    if (isObject(block) && block['type'] === 'text' && typeof block['text'] === 'string') text += block['text'];
  }
  return text;
}

/**
 * Runs [manifest] once on [input] with [credential] and returns the output.
 * Throws [LocalRunFailure].
 */
export async function runManifestLocally(
  manifest: AgentManifest,
  input: string,
  options: { credential: Credential; fetch: typeof fetch; timeoutMs?: number },
): Promise<string> {
  const timeoutMs = options.timeoutMs ?? localRunTimeoutMs;
  const inputLength = codePoints(input);
  if (inputLength > manifest.inputMaxChars) {
    throw new LocalRunFailure(
      'InputTooLong',
      `the input is ${inputLength} characters; the manifest allows ${manifest.inputMaxChars}`,
    );
  }
  const provider = manifest.model.provider;
  const credential = options.credential;
  const request =
    credential.kind === 'workers-ai'
      ? workersAiRequest(manifest, input, credential)
      : anthropicRequest(manifest, input, credential.apiKey);

  const abort = new AbortController();
  let timedOut = false;
  const timer = setTimeout(() => {
    timedOut = true;
    abort.abort();
  }, timeoutMs);
  let status: number;
  let body: string;
  try {
    const response = await options.fetch(request.url, {
      method: 'POST',
      headers: request.headers,
      body: request.body,
      signal: abort.signal,
    });
    status = response.status;
    body = await response.text();
  } catch {
    if (timedOut) {
      throw new LocalRunFailure(
        'Unreachable',
        `${provider} did not answer in ${Math.round(timeoutMs / 1000)} seconds`,
        true,
      );
    }
    throw new LocalRunFailure('Unreachable', `${provider} could not be reached`, true);
  } finally {
    clearTimeout(timer);
  }

  const output = credential.kind === 'workers-ai' ? workersAiText(status, body) : anthropicText(status, body);
  if (output.trim() === '') throw new LocalRunFailure('EmptyOutput', 'the model answered no text');
  const outputLength = codePoints(output);
  if (outputLength > manifest.outputMaxChars) {
    throw new LocalRunFailure(
      'OutputTooLong',
      `the output is ${outputLength} characters; the manifest allows ${manifest.outputMaxChars}`,
    );
  }
  return output;
}
