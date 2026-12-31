/**
 * The deploy rules of an agent manifest, ported from `puls3_domain`
 * (`manifest.dart`, `errors.dart`) for `puls3 run`, `studio create` and
 * `studio update` (ADR-0016 open decision 1, #444).
 *
 * The rules, their order and their messages are the domain's, so a manifest
 * that passes here also passes the server. The server stays the authority:
 * `studio create` and `studio update` still get `InvalidManifest` from it.
 * `test/manifest.test.ts` pins the repository's example manifests and the
 * domain's messages, so the two copies cannot drift unnoticed.
 */

/** The problems, in the domain's order (`ManifestProblem`). */
const problems = [
  'notAnObject',
  'unknownKey',
  'toolsNotSupported',
  'versionInDraft',
  'schemaUnsupported',
  'versionInvalid',
  'nameMalformed',
  'nameMissing',
  'nameTooShort',
  'nameTooLong',
  'descriptionMalformed',
  'descriptionMissing',
  'descriptionTooShort',
  'descriptionTooLong',
  'skillsMalformed',
  'skillsMissing',
  'skillsTooMany',
  'skillIdNotKebabCase',
  'skillNameLength',
  'skillIdDuplicate',
  'modelMalformed',
  'modelMissing',
  'modelProviderNotEnabled',
  'modelNotAllowed',
  'systemPromptMalformed',
  'systemPromptMissing',
  'systemPromptTooShort',
  'systemPromptTooLong',
  'inputMalformed',
  'inputMissing',
  'inputTypeUnsupported',
  'inputMaxCharsTooLow',
  'inputMaxCharsTooHigh',
  'outputMalformed',
  'outputMissing',
  'outputTypeUnsupported',
  'outputMaxCharsTooLow',
  'outputMaxCharsTooHigh',
  'priceMalformed',
  'priceMissing',
  'priceAssetUnsupported',
  'priceNotPositive',
  'priceBelowMinimum',
  'subcontractMalformed',
  'subcontractInvalid',
] as const;

export type ManifestProblem = (typeof problems)[number];

/** `minimumAgentPrice` of the domain: 0.10 USDC, in stroops (ADR-0019 D3). */
export const minimumPriceStroops = 1_000_000;

/** The problems in the domain's order, for the drift test against `errors.dart`. */
export const manifestProblems: readonly ManifestProblem[] = problems;

/** The domain's message for [problem]. */
export function describeProblem(problem: ManifestProblem): string {
  return messages[problem];
}

/** The domain's message for each problem (`InvalidManifest._describe`). */
const messages: Readonly<Record<ManifestProblem, string>> = {
  notAnObject: 'the manifest must be a JSON object',
  unknownKey: 'it has a key the manifest does not allow',
  toolsNotSupported: 'tools are not supported yet',
  versionInDraft: 'a draft must not have a version',
  schemaUnsupported: 'the schema is not supported',
  versionInvalid: 'the version must be from 1 to 9007199254740991',
  nameMalformed: 'name must be text',
  nameMissing: 'name is required',
  nameTooShort: 'name must be at least 3 characters',
  nameTooLong: 'name must be at most 48 characters',
  descriptionMalformed: 'description must be text',
  descriptionMissing: 'description is required',
  descriptionTooShort: 'description must be at least 10 characters',
  descriptionTooLong: 'description must be at most 280 characters',
  skillsMalformed: 'skills must be a list of skills',
  skillsMissing: 'at least one skill is required',
  skillsTooMany: 'at most 5 skills are allowed',
  skillIdNotKebabCase: 'a skill id must be kebab-case',
  skillNameLength: 'a skill name must be 1 to 48 characters',
  skillIdDuplicate: 'skill ids must be unique',
  modelMalformed: 'model must be a provider and an id',
  modelMissing: 'model is required',
  modelProviderNotEnabled: 'the model provider is not enabled',
  modelNotAllowed: 'the model is not allowed',
  systemPromptMalformed: 'system prompt must be text',
  systemPromptMissing: 'system prompt is required',
  systemPromptTooShort: 'system prompt must be at least 20 characters',
  systemPromptTooLong: 'system prompt must be at most 8000 characters',
  inputMalformed: 'input must be a type and a size',
  inputMissing: 'input is required',
  inputTypeUnsupported: 'the input type is not supported',
  inputMaxCharsTooLow: 'input size must be at least 1',
  inputMaxCharsTooHigh: 'input size must be at most 8000',
  outputMalformed: 'output must be a type and a size',
  outputMissing: 'output is required',
  outputTypeUnsupported: 'the output type is not supported',
  outputMaxCharsTooLow: 'output size must be at least 1',
  outputMaxCharsTooHigh: 'output size must be at most 16000',
  priceMalformed: 'price must be a whole number of stroops',
  priceMissing: 'price is required',
  priceAssetUnsupported: 'the price asset must be USDC',
  priceNotPositive: 'price must be greater than zero',
  priceBelowMinimum: 'price must be at least 0.10 USDC',
  subcontractMalformed: 'subcontract must be a child count and a reserve in stroops',
  subcontractInvalid: 'subcontract needs at least 1 child and a reserve of at least 0',
};

/** A manifest that breaks deploy rules, listing every one. */
export class InvalidManifest extends Error {
  override readonly name = 'InvalidManifest';

  constructor(readonly problems: readonly ManifestProblem[]) {
    super(`invalid agent manifest: ${problems.map((p) => messages[p]).join('; ')}`);
  }
}

/**
 * Which models agents may use: the policy the server's Studio applies on
 * deploy (`studioServerModelPolicy`, and `localModelPolicy` in the Dart CLI),
 * so a manifest that runs locally also deploys.
 */
export const modelPolicy = Object.freeze({
  freeProvider: 'workers-ai',
  workersAiModels: Object.freeze(
    new Set(['@cf/meta/llama-3.3-70b-instruct-fp8-fast', '@cf/mistralai/mistral-small-3.1-24b-instruct']),
  ),
  paidProviders: Object.freeze(new Set(['anthropic'])),
});

export interface Skill {
  id: string;
  name: string;
  description: string;
  tags: string[];
}

export interface SubcontractOptIn {
  maxChildren: number;
  suggestedReserve: number;
}

/** A manifest that passed every deploy rule. Lengths count Unicode code points. */
export interface AgentManifest {
  /** 1 for a draft document (no `version`), else the document's version. */
  version: number;
  name: string;
  description: string;
  skills: Skill[];
  model: { provider: string; id: string };
  systemPrompt: string;
  inputType: 'text';
  inputMaxChars: number;
  outputType: 'text' | 'markdown';
  outputMaxChars: number;
  /** In USDC stroops. */
  price: number;
  subcontract: SubcontractOptIn | null;
  /**
   * Whether the file has a `subcontract` key, `null` included. A Studio
   * export leaves it out when the agent never subcontracts, so only an
   * explicit `null` says to remove one (`studio update`).
   */
  subcontractStated: boolean;
}

const maxWireInteger = 9007199254740991;
const schemaId = 'puls3.agent-manifest/v1';
const kebabCase = /^[a-z0-9]+(-[a-z0-9]+)*$/;
const draftKeys = new Set([
  'name',
  'description',
  'skills',
  'model',
  'system_prompt',
  'input',
  'output',
  'price',
  'subcontract',
  'version',
]);

/** Unicode code points in [text], as Dart's `runes.length`. */
export function codePoints(text: string): number {
  let n = 0;
  for (const _ of text) n++;
  return n;
}

/** A JSON number that is a whole number within 2^53-1, or null. */
function wireInteger(value: unknown): number | null {
  return typeof value === 'number' && Number.isInteger(value) && Math.abs(value) <= maxWireInteger ? value : null;
}

function isObject(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

interface Draft {
  name: string | null;
  description: string | null;
  skills: Skill[] | null;
  model: { provider: string; id: string } | null;
  systemPrompt: string | null;
  inputType: 'text' | null;
  inputMaxChars: number | null;
  outputType: 'text' | 'markdown' | null;
  outputMaxChars: number | null;
  price: number | null;
  subcontract: SubcontractOptIn | null;
}

/** Problems a later one makes redundant (`_supersededBy`). */
const supersededBy: Partial<Record<ManifestProblem, readonly ManifestProblem[]>> = {
  nameMissing: ['nameMalformed'],
  descriptionMissing: ['descriptionMalformed'],
  skillsMissing: ['skillsMalformed', 'skillIdNotKebabCase', 'skillNameLength'],
  modelMissing: ['modelMalformed'],
  systemPromptMissing: ['systemPromptMalformed'],
  inputMissing: ['inputMalformed'],
  outputMissing: ['outputMalformed'],
  priceMissing: ['priceMalformed', 'priceAssetUnsupported'],
};

function merge(parse: ManifestProblem[], check: ManifestProblem[]): ManifestProblem[] {
  if (parse.includes('notAnObject')) return parse;
  const all = [...new Set([...parse, ...check])].sort((a, b) => problems.indexOf(a) - problems.indexOf(b));
  return all.filter((p) => !(supersededBy[p] ?? []).some((q) => all.includes(q)));
}

function parseDocument(
  json: unknown,
  manifest: boolean,
): { found: ManifestProblem[]; draft: Draft; version: number | null } {
  const found: ManifestProblem[] = [];
  const empty: Draft = {
    name: null,
    description: null,
    skills: null,
    model: null,
    systemPrompt: null,
    inputType: null,
    inputMaxChars: null,
    outputType: null,
    outputMaxChars: null,
    price: null,
    subcontract: null,
  };
  const object = (value: unknown, keys: ReadonlySet<string>, malformed: ManifestProblem) => {
    if (value === null || value === undefined) return null;
    if (!isObject(value)) {
      found.push(malformed);
      return null;
    }
    for (const key of Object.keys(value)) {
      if (key === 'tools') found.push('toolsNotSupported');
      else if (!keys.has(key)) found.push('unknownKey');
    }
    return value;
  };
  const text = (from: Record<string, unknown>, key: string, bad: ManifestProblem): string | null => {
    const value = from[key];
    if (value === null || value === undefined) return null;
    if (typeof value === 'string') return value;
    found.push(bad);
    return null;
  };
  const whole = (from: Record<string, unknown>, key: string, bad: ManifestProblem): number | null => {
    const value = from[key];
    if (value === null || value === undefined) return null;
    const n = wireInteger(value);
    if (n !== null) return n;
    found.push(bad);
    return null;
  };
  const section = <T extends string>(
    value: unknown,
    types: readonly T[],
    malformed: ManifestProblem,
    unsupported: ManifestProblem,
  ): [T | null, number | null] => {
    const map = object(value, new Set(['type', 'max_chars']), malformed);
    if (map === null) return [null, null];
    const name = text(map, 'type', malformed);
    const type = types.find((t) => t === name) ?? null;
    if (name !== null && type === null) found.push(unsupported);
    return [type, whole(map, 'max_chars', malformed)];
  };

  if (!isObject(json)) return { found: ['notAnObject'], draft: empty, version: null };
  const doc = object(json, new Set([...draftKeys, ...(manifest ? ['schema'] : [])]), 'notAnObject')!;

  let version: number | null = null;
  if (manifest) {
    const schema = doc['schema'];
    if (schema !== null && schema !== undefined && schema !== schemaId) found.push('schemaUnsupported');
    const n = wireInteger(doc['version']);
    version = n !== null && n >= 1 ? n : null;
    if (version === null) found.push('versionInvalid');
  } else if ('version' in doc) {
    found.push('versionInDraft');
  }

  const draft: Draft = { ...empty };
  draft.name = text(doc, 'name', 'nameMalformed');
  draft.description = text(doc, 'description', 'descriptionMalformed');

  const rawSkills = doc['skills'];
  if (Array.isArray(rawSkills)) {
    const skills: Skill[] = [];
    for (const item of rawSkills) {
      const map = object(item ?? 0, new Set(['id', 'name', 'description', 'tags']), 'skillsMalformed');
      if (map === null) continue;
      const id = map['id'] ?? '';
      const name = map['name'] ?? '';
      const about = map['description'] ?? '';
      const tags = map['tags'] ?? [];
      if (
        typeof id !== 'string' ||
        typeof name !== 'string' ||
        typeof about !== 'string' ||
        !Array.isArray(tags) ||
        !tags.every((t) => typeof t === 'string')
      ) {
        found.push('skillsMalformed');
        continue;
      }
      if (!kebabCase.test(id)) {
        found.push('skillIdNotKebabCase');
        continue;
      }
      if (name === '' || codePoints(name) > 48) {
        found.push('skillNameLength');
        continue;
      }
      skills.push({ id, name, description: about, tags: tags as string[] });
    }
    draft.skills = skills;
  } else if (rawSkills !== null && rawSkills !== undefined) {
    found.push('skillsMalformed');
  }

  const modelMap = object(doc['model'], new Set(['provider', 'id']), 'modelMalformed');
  if (modelMap !== null) {
    const provider = modelMap['provider'];
    const id = modelMap['id'];
    if (
      typeof provider !== 'string' ||
      typeof id !== 'string' ||
      provider.length > 32 ||
      !kebabCase.test(provider) ||
      id === '' ||
      codePoints(id) > 128 ||
      /\s/.test(id)
    ) {
      found.push('modelMalformed');
    } else {
      draft.model = { provider, id };
    }
  }

  draft.systemPrompt = text(doc, 'system_prompt', 'systemPromptMalformed');
  [draft.inputType, draft.inputMaxChars] = section(
    doc['input'],
    ['text'] as const,
    'inputMalformed',
    'inputTypeUnsupported',
  );
  [draft.outputType, draft.outputMaxChars] = section(
    doc['output'],
    ['text', 'markdown'] as const,
    'outputMalformed',
    'outputTypeUnsupported',
  );

  const priceMap = object(doc['price'], new Set(['asset', 'amount']), 'priceMalformed');
  if (priceMap !== null) {
    if (priceMap['asset'] !== 'USDC') found.push('priceAssetUnsupported');
    const amount = whole(priceMap, 'amount', 'priceMalformed');
    if (amount !== null && amount < 0) found.push('priceMalformed');
    else draft.price = amount;
  }

  const subcontractMap = object(
    doc['subcontract'],
    new Set(['max_children', 'suggested_reserve']),
    'subcontractMalformed',
  );
  if (subcontractMap !== null) {
    const children = wireInteger(subcontractMap['max_children']);
    const reserve = wireInteger(subcontractMap['suggested_reserve']);
    if (children === null || reserve === null) found.push('subcontractMalformed');
    else if (children < 1 || reserve < 0) found.push('subcontractInvalid');
    else draft.subcontract = { maxChildren: children, suggestedReserve: reserve };
  }

  return { found, draft, version };
}

/**
 * The rules [draft] breaks, in field order, as `_check` in the domain. With
 * [forDeploy] every deploy rule (`problemsForDeploy`); without it only what
 * makes a draft malformed, as `AgentManifestDraft.fromJson` checks.
 */
function check(draft: Draft, forDeploy: boolean): ManifestProblem[] {
  const found: ManifestProblem[] = [];
  const text = (
    value: string | null,
    min: number,
    max: number,
    missing: ManifestProblem,
    tooShort: ManifestProblem,
    tooLong: ManifestProblem,
  ) => {
    const length = value === null ? 0 : codePoints(value);
    if (value === null || value.trim() === '') {
      if (forDeploy) found.push(missing);
    } else if (length > max) found.push(tooLong);
    else if (forDeploy && length < min) found.push(tooShort);
  };
  const chars = (
    present: boolean,
    max: number | null,
    limit: number,
    missing: ManifestProblem,
    tooLow: ManifestProblem,
    tooHigh: ManifestProblem,
  ) => {
    if (max !== null && max > limit) found.push(tooHigh);
    else if (max !== null && max < 1) found.push(tooLow);
    else if (forDeploy && (!present || max === null)) found.push(missing);
  };

  text(draft.name, 3, 48, 'nameMissing', 'nameTooShort', 'nameTooLong');
  text(draft.description, 10, 280, 'descriptionMissing', 'descriptionTooShort', 'descriptionTooLong');
  const skills = draft.skills;
  if (skills === null || skills.length === 0) {
    if (forDeploy) found.push('skillsMissing');
  } else {
    if (skills.length > 5) found.push('skillsTooMany');
    if (new Set(skills.map((s) => s.id)).size !== skills.length) found.push('skillIdDuplicate');
  }
  const model = draft.model;
  if (model === null) {
    if (forDeploy) found.push('modelMissing');
  } else if (forDeploy && !allows(model)) {
    found.push(model.provider === modelPolicy.freeProvider ? 'modelNotAllowed' : 'modelProviderNotEnabled');
  }
  text(draft.systemPrompt, 20, 8000, 'systemPromptMissing', 'systemPromptTooShort', 'systemPromptTooLong');
  chars(
    draft.inputType !== null,
    draft.inputMaxChars,
    8000,
    'inputMissing',
    'inputMaxCharsTooLow',
    'inputMaxCharsTooHigh',
  );
  chars(
    draft.outputType !== null,
    draft.outputMaxChars,
    16000,
    'outputMissing',
    'outputMaxCharsTooLow',
    'outputMaxCharsTooHigh',
  );
  if (draft.price === null) {
    if (forDeploy) found.push('priceMissing');
  } else if (forDeploy && draft.price <= 0) found.push('priceNotPositive');
  else if (forDeploy && draft.price < minimumPriceStroops) found.push('priceBelowMinimum');
  return found;
}

function allows(model: { provider: string; id: string }): boolean {
  return model.provider === modelPolicy.freeProvider
    ? modelPolicy.workersAiModels.has(model.id)
    : modelPolicy.paidProviders.has(model.provider);
}

/**
 * Reads a deployable manifest from its wire document: a Studio draft (no
 * `version`) or a deployed manifest (`schema` and `version`), as
 * `parseLocalManifest` does in the Dart CLI. Throws [InvalidManifest]
 * listing every broken deploy rule.
 */
export function parseManifest(json: unknown): AgentManifest {
  const deployed = isObject(json) && 'version' in json;
  const { found, draft, version } = parseDocument(json, deployed);
  // A deployed manifest is parsed and checked in one pass
  // (`AgentManifest.fromJson`). A draft is parsed first and only then checked
  // for deploy (`AgentManifestDraft.fromJson`, then `validate`), so a
  // malformed draft lists only what makes it malformed.
  const parsed = merge(found, check(draft, deployed));
  if (parsed.length > 0) throw new InvalidManifest(parsed);
  if (!deployed) {
    const forDeploy = check(draft, true);
    if (forDeploy.length > 0) throw new InvalidManifest(forDeploy);
  }
  return {
    version: deployed ? version! : 1,
    name: draft.name!,
    description: draft.description!,
    skills: draft.skills!,
    model: draft.model!,
    systemPrompt: draft.systemPrompt!,
    inputType: draft.inputType!,
    inputMaxChars: draft.inputMaxChars!,
    outputType: draft.outputType!,
    outputMaxChars: draft.outputMaxChars!,
    price: draft.price!,
    subcontract: draft.subcontract,
    subcontractStated: isObject(json) && Object.hasOwn(json, 'subcontract'),
  };
}
