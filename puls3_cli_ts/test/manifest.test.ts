/**
 * The manifest rules are a copy of `puls3_domain` (ADR-0016 open decision 1).
 * These tests read the Dart sources and the repository's examples, so the
 * copy fails here the day the domain changes and the CLI does not.
 */
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { describe, test } from 'node:test';

import { describeProblem, InvalidManifest, manifestProblems, modelPolicy, parseManifest } from '../src/manifest.js';
import { manifest } from './support.js';

const repo = '..';
const read = (path: string) => readFileSync(`${repo}/${path}`, 'utf8');
const example = (file: string) => JSON.parse(read(`docs/architecture/examples/${file}`)) as unknown;

function problemsOf(doc: unknown): string[] {
  try {
    parseManifest(doc);
  } catch (e) {
    if (e instanceof InvalidManifest) return [...e.problems];
    throw e;
  }
  return [];
}

describe('the copy matches puls3_domain', () => {
  const errors = read('puls3_domain/lib/src/errors.dart');

  test('ManifestProblem has the same values in the same order', () => {
    const body = /enum ManifestProblem \{([^}]*)\}/.exec(errors)![1]!;
    const dart = body
      .split(',')
      .map((s) => s.trim())
      .filter((s) => s !== '');
    assert.deepEqual([...manifestProblems], dart);
  });

  test('every message is the domain message', () => {
    const describe = errors.slice(errors.indexOf('static String _describe'));
    for (const problem of manifestProblems) {
      const match = new RegExp(`ManifestProblem\\.${problem} =>\\s*'([^']*)'`).exec(describe);
      assert.ok(match !== null, `no Dart message for ${problem}`);
      assert.equal(describeProblem(problem), match![1], problem);
    }
  });

  test('the model policy is the server Studio policy', () => {
    const policy = read('puls3_server/lib/src/studio/studio_model_policy.dart');
    const models = /workersAiModels: \{([^}]*)\}/
      .exec(policy)![1]!
      .match(/'([^']+)'/g)!
      .map((s) => s.slice(1, -1));
    const paid = /paidProviders: \{([^}]*)\}/
      .exec(policy)![1]!
      .match(/'([^']+)'/g)!
      .map((s) => s.slice(1, -1));
    assert.deepEqual([...modelPolicy.workersAiModels].sort(), models.sort());
    assert.deepEqual([...modelPolicy.paidProviders].sort(), paid.sort());
  });
});

describe('the repository examples', () => {
  test('both deployable examples pass, as in the domain tests (S38, S39)', () => {
    const copyForge = parseManifest(example('agent-manifest.example.json'));
    assert.equal(copyForge.model.provider, 'anthropic');
    assert.equal(copyForge.version, 1);
    const workersAi = parseManifest(example('agent-manifest.workers-ai.example.json'));
    assert.equal(workersAi.model.provider, 'workers-ai');
  });

  test('the tools example passes its shape rules; the listing is checked by the server', () => {
    const tools = parseManifest(example('agent-manifest.tools.example.json'));
    assert.deepEqual(tools.tools, [
      { integration: 'tia', operation: 'getRoute' },
      { integration: 'tia', operation: 'getQuote' },
    ]);
    assert.deepEqual(tools.toolsBudget, { maxSpendPerHire: 5000000, maxSpendPerDay: 50000000 });
  });

  test('the CLI examples pass, including the quickstart one', () => {
    for (const file of ['soroban_pre_audit.json', 'quickstart_summarizer.json']) {
      parseManifest(JSON.parse(readFileSync(`example/${file}`, 'utf8')));
    }
  });
});

describe('the shared invalid manifests (ADR-0016 D5)', () => {
  // puls3_domain/test/manifest_test.dart reads the same file, so the two
  // copies of the rules cannot disagree on whether a manifest is broken.
  const fixture = JSON.parse(read('docs/architecture/examples/manifest-problems.json')) as {
    policy: { workers_ai_models: string[]; paid_providers: string[] };
    cases: { case: string; document: unknown; problems: string[] }[];
  };

  test('its policy is the CLI policy', () => {
    assert.deepEqual(fixture.policy.workers_ai_models, [...modelPolicy.workersAiModels].sort());
    assert.deepEqual(fixture.policy.paid_providers, [...modelPolicy.paidProviders].sort());
  });

  test('has cases, and every problem is a ManifestProblem', () => {
    assert.ok(fixture.cases.length > 30);
    for (const c of fixture.cases) {
      for (const p of c.problems) assert.ok((manifestProblems as readonly string[]).includes(p), `${c.case}: ${p}`);
    }
  });

  for (const c of fixture.cases) {
    test(c.case, () => {
      assert.deepEqual(problemsOf(c.document), c.problems);
    });
  }
});

describe('rules', () => {
  test('a document that is not an object is only that problem', () => {
    assert.deepEqual(problemsOf([]), ['notAnObject']);
    assert.deepEqual(problemsOf('x'), ['notAnObject']);
  });

  test('an empty object lists every missing field in field order', () => {
    assert.deepEqual(problemsOf({}), [
      'nameMissing',
      'descriptionMissing',
      'skillsMissing',
      'modelMissing',
      'systemPromptMissing',
      'inputMissing',
      'outputMissing',
      'priceMissing',
    ]);
  });

  test('lengths count code points, as runes in Dart', () => {
    assert.deepEqual(problemsOf(manifest({ overrides: { name: '😀😀😀' } })), []);
    assert.deepEqual(problemsOf(manifest({ overrides: { name: '😀😀' } })), ['nameTooShort']);
    assert.deepEqual(problemsOf(manifest({ overrides: { name: 'x'.repeat(49) } })), ['nameTooLong']);
  });

  test('a blank required text is missing, not too short', () => {
    assert.deepEqual(problemsOf(manifest({ overrides: { name: '   ' } })), ['nameMissing']);
  });

  test('a wrong type is malformed and supersedes missing', () => {
    assert.deepEqual(problemsOf(manifest({ overrides: { name: 3 } })), ['nameMalformed']);
    assert.deepEqual(problemsOf(manifest({ overrides: { price: 'five' } })), ['priceMalformed']);
  });

  test('skills: count, kebab-case ids, name length and duplicates', () => {
    const skill = (id: string, name = 'A skill') => ({ id, name, description: '', tags: [] });
    assert.deepEqual(problemsOf(manifest({ overrides: { skills: [] } })), ['skillsMissing']);
    assert.deepEqual(
      problemsOf(manifest({ overrides: { skills: ['a', 'b', 'c', 'd', 'e', 'f'].map((id) => skill(id)) } })),
      ['skillsTooMany'],
    );
    // A bad skill supersedes skillsMissing, as `_supersededBy` in the domain says.
    assert.deepEqual(problemsOf(manifest({ overrides: { skills: [skill('Not_Kebab')] } })), ['skillIdNotKebabCase']);
    assert.deepEqual(problemsOf(manifest({ overrides: { skills: [skill('ok'), skill('Bad id')] } })), [
      'skillIdNotKebabCase',
    ]);
    assert.deepEqual(problemsOf(manifest({ overrides: { skills: [skill('ok'), skill('two', '')] } })), [
      'skillNameLength',
    ]);
    assert.deepEqual(problemsOf(manifest({ overrides: { skills: [skill('same'), skill('same')] } })), [
      'skillIdDuplicate',
    ]);
  });

  test('model: the policy decides', () => {
    assert.deepEqual(problemsOf(manifest({ modelId: '@cf/other/model' })), ['modelNotAllowed']);
    assert.deepEqual(problemsOf(manifest({ provider: 'openai', modelId: 'gpt' })), ['modelProviderNotEnabled']);
    assert.deepEqual(problemsOf(manifest({ provider: 'Not Kebab', modelId: 'x' })), ['modelMalformed']);
    assert.deepEqual(problemsOf(manifest({ provider: 'anthropic', modelId: 'has space' })), ['modelMalformed']);
  });

  test('input and output sizes and types', () => {
    assert.deepEqual(problemsOf(manifest({ inputMaxChars: 8001 })), ['inputMaxCharsTooHigh']);
    assert.deepEqual(problemsOf(manifest({ inputMaxChars: 0 })), ['inputMaxCharsTooLow']);
    assert.deepEqual(problemsOf(manifest({ outputMaxChars: 16_001 })), ['outputMaxCharsTooHigh']);
    // A draft that does not parse lists only what makes it malformed, as
    // `AgentManifestDraft.fromJson` does: not the deploy rule it also breaks.
    assert.deepEqual(problemsOf(manifest({ overrides: { input: { type: 'image', max_chars: 10 } } })), [
      'inputTypeUnsupported',
    ]);
    // A deployed manifest is parsed and checked in one pass, so it lists both.
    assert.deepEqual(
      problemsOf({
        ...manifest({ overrides: { input: { type: 'image', max_chars: 10 } } }),
        schema: 'puls3.agent-manifest/v1',
        version: 1,
      }),
      ['inputMissing', 'inputTypeUnsupported'],
    );
  });

  test('price: asset, whole stroops, positive', () => {
    assert.deepEqual(problemsOf(manifest({ overrides: { price: { asset: 'XLM', amount: 1 } } })), [
      'priceAssetUnsupported',
    ]);
    assert.deepEqual(problemsOf(manifest({ overrides: { price: { asset: 'USDC', amount: 1.5 } } })), [
      'priceMalformed',
    ]);
    assert.deepEqual(problemsOf(manifest({ overrides: { price: { asset: 'USDC', amount: 0 } } })), [
      'priceNotPositive',
    ]);
    assert.deepEqual(problemsOf(manifest({ overrides: { price: { asset: 'USDC', amount: -1 } } })), ['priceMalformed']);
    assert.deepEqual(problemsOf(manifest({ overrides: { price: { asset: 'USDC', amount: 900_000 } } })), [
      'priceBelowMinimum',
    ]);
    assert.equal(
      parseManifest(manifest({ overrides: { price: { asset: 'USDC', amount: 1_000_000 } } })).price,
      1_000_000,
    );
  });

  test('unknown keys, tools and version rules', () => {
    assert.deepEqual(problemsOf(manifest({ overrides: { extra: 1 } })), ['unknownKey']);
    assert.deepEqual(problemsOf(manifest({ overrides: { tools: [] } })), ['toolsEmpty']);
    assert.deepEqual(
      problemsOf(
        manifest({
          overrides: { model: { provider: 'workers-ai', id: '@cf/meta/llama-3.3-70b-instruct-fp8-fast', tools: 1 } },
        }),
      ),
      ['unknownKey'],
    );
    assert.deepEqual(problemsOf({ ...manifest(), version: 0 }), ['versionInvalid']);
    assert.deepEqual(problemsOf({ ...manifest(), version: 2, schema: 'other' }), ['schemaUnsupported']);
    assert.equal(parseManifest({ ...manifest(), version: 7, schema: 'puls3.agent-manifest/v1' }).version, 7);
  });

  test('subcontract: shape and bounds', () => {
    assert.deepEqual(problemsOf(manifest({ overrides: { subcontract: { max_children: 2 } } })), [
      'subcontractMalformed',
    ]);
    assert.deepEqual(problemsOf(manifest({ overrides: { subcontract: { max_children: 0, suggested_reserve: 0 } } })), [
      'subcontractInvalid',
    ]);
    assert.deepEqual(
      parseManifest(manifest({ overrides: { subcontract: { max_children: 2, suggested_reserve: 5 } } })).subcontract,
      {
        maxChildren: 2,
        suggestedReserve: 5,
      },
    );
  });

  test('subcontract: whether the file states it, null included', () => {
    const left = parseManifest(manifest());
    assert.equal(left.subcontract, null);
    assert.equal(left.subcontractStated, false);
    const removed = parseManifest(manifest({ overrides: { subcontract: null } }));
    assert.equal(removed.subcontract, null);
    assert.equal(removed.subcontractStated, true);
    assert.equal(
      parseManifest(manifest({ overrides: { subcontract: { max_children: 1, suggested_reserve: 0 } } }))
        .subcontractStated,
      true,
    );
  });

  test('the message joins every problem in order', () => {
    assert.equal(
      new InvalidManifest(['nameMissing', 'priceNotPositive']).message,
      'invalid agent manifest: name is required; price must be greater than zero',
    );
  });
});
