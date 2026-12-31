import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:puls3_domain/puls3_domain.dart';
import 'package:test/test.dart';

/// Matches an [InvalidManifest] whose problem list equals [expected].
Matcher problems(List<ManifestProblem> expected) => throwsA(
  isA<InvalidManifest>().having((e) => e.problems, 'problems', expected),
);

final policy = ModelPolicy(
  workersAiModels: {'@cf/meta/llama-3.3-70b-instruct-fp8-fast'},
  paidProviders: {'anthropic'},
);

final llama = ModelId(
  provider: 'workers-ai',
  id: '@cf/meta/llama-3.3-70b-instruct-fp8-fast',
);

Skill skill([String id = 'rewrite']) => Skill(id: id, name: 'Rewrite');

/// A draft that passes every deploy rule; [overrides] replace single fields.
AgentManifestDraft complete({
  String? name,
  String? description,
  List<Skill>? skills,
  ModelId? model,
  String? systemPrompt,
  int? inputMaxChars,
  int? outputMaxChars,
  UsdcAmount? price,
}) => AgentManifestDraft(
  name: name ?? 'Copy Forge',
  description: description ?? 'Rewrites marketing copy.',
  skills: skills ?? [skill()],
  model: model ?? llama,
  systemPrompt: systemPrompt ?? 'You rewrite copy in a clear voice.',
  inputType: InputType.text,
  inputMaxChars: inputMaxChars ?? 4000,
  outputType: OutputType.markdown,
  outputMaxChars: outputMaxChars ?? 8000,
  price: price ?? UsdcAmount.stroops(3000000),
);

List<ManifestProblem> deploy(AgentManifestDraft d) =>
    d.problemsForDeploy(policy);

String runes(int n) => 'a' * n;

void main() {
  group('I25 ManifestVersion', () {
    test('rejects 0 and negative numbers', () {
      for (final v in [0, -1]) {
        expect(
          () => ManifestVersion(v),
          problems([ManifestProblem.versionInvalid]),
          reason: '$v',
        );
      }
    });

    test('accepts 1 and larger', () {
      expect(ManifestVersion(1).value, 1);
      expect(ManifestVersion(42).value, 42);
    });

    test('first is 1', () {
      expect(ManifestVersion.first, ManifestVersion(1));
    });

    test('next is the following number and leaves the original alone', () {
      final v3 = ManifestVersion(3);
      expect(v3.next(), ManifestVersion(4));
      expect(v3.value, 3);
    });

    test('caps at 2^53-1 and next() at the cap fails with a typed problem', () {
      const cap = 9007199254740991;
      expect(ManifestVersion(cap).value, cap);
      expect(
        () => ManifestVersion(cap + 1),
        problems([ManifestProblem.versionInvalid]),
      );
      expect(
        () => ManifestVersion(cap).next(),
        problems([ManifestProblem.versionInvalid]),
      );
      expect(ManifestVersion(cap - 1).next(), ManifestVersion(cap));
    });

    test('orders by value and has value equality', () {
      expect(ManifestVersion(2).compareTo(ManifestVersion(3)), lessThan(0));
      expect(ManifestVersion(3).compareTo(ManifestVersion(2)), greaterThan(0));
      expect(ManifestVersion(2), ManifestVersion(2));
      expect(ManifestVersion(2).hashCode, ManifestVersion(2).hashCode);
    });
  });

  group('I23 ModelId', () {
    test('holds a provider and an id and has value equality', () {
      final m = ModelId(provider: 'anthropic', id: 'claude-sonnet-4');
      expect(m.provider, 'anthropic');
      expect(m.id, 'claude-sonnet-4');
      expect(
        m,
        ModelId(provider: 'anthropic', id: 'claude-sonnet-4'),
      );
      expect(
        m.hashCode,
        ModelId(provider: 'anthropic', id: 'claude-sonnet-4').hashCode,
      );
      expect(m, isNot(ModelId(provider: 'anthropic', id: 'other')));
      expect(m, isNot(ModelId(provider: 'openai', id: 'claude-sonnet-4')));
    });

    test('accepts a workers-ai id with slashes, dots and at sign', () {
      final m = ModelId(
        provider: 'workers-ai',
        id: '@cf/meta/llama-3.3-70b-instruct-fp8-fast',
      );
      expect(m.id, '@cf/meta/llama-3.3-70b-instruct-fp8-fast');
    });

    test('provider must be kebab-case', () {
      for (final p in ['', 'Anthropic', 'open ai', 'open_ai', '-a', 'a-']) {
        expect(
          () => ModelId(provider: p, id: 'x'),
          problems([ManifestProblem.modelMalformed]),
          reason: p,
        );
      }
    });

    test('provider is at most 32 characters', () {
      expect(ModelId(provider: 'a' * 32, id: 'x').provider, 'a' * 32);
      expect(
        () => ModelId(provider: 'a' * 33, id: 'x'),
        problems([ManifestProblem.modelMalformed]),
      );
    });

    test('id is at most 128 runes', () {
      expect(ModelId(provider: 'acme', id: 'x' * 128).id, 'x' * 128);
      expect(
        () => ModelId(provider: 'acme', id: 'x' * 129),
        problems([ManifestProblem.modelMalformed]),
      );
      // Emoji are one rune but two UTF-16 units: 128 of them still pass.
      expect(ModelId(provider: 'acme', id: '😀' * 128).id.runes.length, 128);
    });

    test('id must be non-blank and without whitespace', () {
      for (final id in ['', ' ', 'a b', 'a\tb', 'a\nb', ' a', 'a ']) {
        expect(
          () => ModelId(provider: 'acme', id: id),
          problems([ManifestProblem.modelMalformed]),
          reason: id,
        );
      }
    });
  });

  group('I24 ModelPolicy', () {
    final llama = ModelId(
      provider: 'workers-ai',
      id: '@cf/meta/llama-3.3-70b-instruct-fp8-fast',
    );
    ModelPolicy policy({
      Set<String> workersAiModels = const {
        '@cf/meta/llama-3.3-70b-instruct-fp8-fast',
      },
      Set<String> paidProviders = const {'anthropic'},
    }) => ModelPolicy(
      workersAiModels: workersAiModels,
      paidProviders: paidProviders,
    );

    test('free provider is workers-ai', () {
      expect(ModelPolicy.freeProvider, 'workers-ai');
    });

    test('allows a workers-ai model on the allowlist', () {
      expect(policy().allows(llama), isTrue);
    });

    test('rejects a workers-ai model off the allowlist', () {
      expect(policy(workersAiModels: const {}).allows(llama), isFalse);
      expect(
        policy().allows(ModelId(provider: 'workers-ai', id: 'other')),
        isFalse,
      );
    });

    test('allows any id of an enabled paid provider', () {
      final p = policy();
      expect(p.allows(ModelId(provider: 'anthropic', id: 'claude-x')), isTrue);
      expect(p.allows(ModelId(provider: 'anthropic', id: 'anything')), isTrue);
    });

    test('rejects a disabled or unknown paid provider', () {
      final p = policy();
      expect(p.allows(ModelId(provider: 'openai', id: 'gpt-x')), isFalse);
      expect(p.allows(ModelId(provider: 'acme', id: 'x')), isFalse);
      expect(
        policy(paidProviders: const {}).allows(
          ModelId(provider: 'anthropic', id: 'claude-x'),
        ),
        isFalse,
      );
    });

    test('isPaid is false only for workers-ai', () {
      final p = policy();
      expect(p.isPaid('workers-ai'), isFalse);
      expect(p.isPaid('anthropic'), isTrue);
      expect(p.isPaid('openai'), isTrue);
    });

    test('workers-ai cannot be a paid provider', () {
      expect(
        () => policy(paidProviders: const {'anthropic', 'workers-ai'}),
        throwsArgumentError,
      );
    });

    test('copies its sets so later changes do not leak in', () {
      final models = {'@cf/meta/llama-3.3-70b-instruct-fp8-fast'};
      final paid = {'anthropic'};
      final p = policy(workersAiModels: models, paidProviders: paid);
      models.clear();
      paid.add('openai');
      expect(p.allows(llama), isTrue);
      expect(p.allows(ModelId(provider: 'openai', id: 'gpt-x')), isFalse);
      expect(() => p.workersAiModels.add('x'), throwsUnsupportedError);
      expect(() => p.paidProviders.add('x'), throwsUnsupportedError);
    });
  });

  group('I27 Text rules', () {
    test('count runes, so 3 emoji are a valid name', () {
      expect(deploy(complete(name: '😀😀😀')), isEmpty);
    });

    test('whitespace-only text is missing and is never trimmed', () {
      expect(deploy(complete(name: ' ' * 10)), [ManifestProblem.nameMissing]);
      expect(deploy(complete(description: ' ' * 20)), [
        ManifestProblem.descriptionMissing,
      ]);
      final kept = complete(name: '  abc  ');
      expect(kept.name, '  abc  ');
      expect(deploy(kept), isEmpty);
    });

    test('name, description and system prompt boundaries', () {
      final cases = <(String, int, int, ManifestProblem, ManifestProblem)>[
        (
          'name',
          3,
          48,
          ManifestProblem.nameTooShort,
          ManifestProblem.nameTooLong,
        ),
        (
          'description',
          10,
          280,
          ManifestProblem.descriptionTooShort,
          ManifestProblem.descriptionTooLong,
        ),
        (
          'systemPrompt',
          20,
          8000,
          ManifestProblem.systemPromptTooShort,
          ManifestProblem.systemPromptTooLong,
        ),
      ];
      AgentManifestDraft build(String field, String text) => complete(
        name: field == 'name' ? text : null,
        description: field == 'description' ? text : null,
        systemPrompt: field == 'systemPrompt' ? text : null,
      );
      for (final (field, min, max, tooShort, tooLong) in cases) {
        expect(deploy(build(field, runes(min))), isEmpty, reason: field);
        expect(deploy(build(field, runes(max))), isEmpty, reason: field);
        expect(deploy(build(field, runes(min - 1))), [tooShort]);
        expect(
          () => build(field, runes(max + 1)),
          problems([tooLong]),
          reason: field,
        );
      }
    });
  });

  group('I28-I31 Field rules', () {
    test('skills: 1 to 5 pass, 0 is missing, 6 is too many', () {
      List<Skill> n(int c) => [for (var i = 0; i < c; i++) skill('s$i')];
      expect(deploy(complete(skills: n(1))), isEmpty);
      expect(deploy(complete(skills: n(5))), isEmpty);
      expect(deploy(complete(skills: n(0))), [ManifestProblem.skillsMissing]);
      expect(
        () => complete(skills: n(6)),
        problems([
          ManifestProblem.skillsTooMany,
        ]),
      );
    });

    test('skills: a duplicate id is rejected, even in a draft', () {
      expect(
        () => complete(skills: [skill('a'), skill('a')]),
        problems([ManifestProblem.skillIdDuplicate]),
      );
    });

    test('input and output max chars: boundaries', () {
      expect(deploy(complete(inputMaxChars: 1, outputMaxChars: 1)), isEmpty);
      expect(
        deploy(complete(inputMaxChars: 8000, outputMaxChars: 16000)),
        isEmpty,
      );
    });

    test('S43 non-positive max chars are rejected in draft and deploy', () {
      for (final (input, output) in [(0, 1), (1, 0), (-1, 1), (1, -5)]) {
        final inLow = input < 1, outLow = output < 1;
        final expected = [
          if (inLow) ManifestProblem.inputMaxCharsTooLow,
          if (outLow) ManifestProblem.outputMaxCharsTooLow,
        ];
        expect(
          () =>
              AgentManifestDraft(inputMaxChars: input, outputMaxChars: output),
          problems(expected),
          reason: '$input $output',
        );
        expect(
          () => AgentManifestDraft.fromJson({
            'input': {'type': 'text', 'max_chars': input},
            'output': {'type': 'markdown', 'max_chars': output},
          }),
          problems(expected),
          reason: '$input $output',
        );
        expect(
          () => AgentManifest.fromJson(
            draftDoc()
              ..['version'] = 1
              ..['input'] = {'type': 'text', 'max_chars': input}
              ..['output'] = {'type': 'markdown', 'max_chars': output},
            policy,
          ),
          problems(expected),
          reason: '$input $output',
        );
      }
    });

    test('input and output are missing when unset', () {
      expect(
        deploy(AgentManifestDraft(inputMaxChars: 5)),
        contains(
          ManifestProblem.inputMissing,
        ),
      );
      expect(
        deploy(AgentManifestDraft(outputType: OutputType.text)),
        contains(
          ManifestProblem.outputMissing,
        ),
      );
    });

    test('price: 0.10 USDC passes, 0.09 is below the minimum', () {
      expect(deploy(complete(price: UsdcAmount.stroops(1000000))), isEmpty);
      for (final stroops in [1, 900000, 999999]) {
        expect(deploy(complete(price: UsdcAmount.stroops(stroops))), [
          ManifestProblem.priceBelowMinimum,
        ], reason: '$stroops');
      }
    });

    test('a published version keeps a price below the minimum, not zero', () {
      final old = complete(price: UsdcAmount.stroops(900000));
      expect(
        old.validatePublished(policy, ManifestVersion.first).price,
        UsdcAmount.stroops(900000),
      );
      expect(
        () => complete(
          price: UsdcAmount.zero,
        ).validatePublished(policy, ManifestVersion.first),
        problems([ManifestProblem.priceNotPositive]),
      );
    });

    test('price: zero is not positive, unset is missing', () {
      expect(deploy(complete(price: UsdcAmount.zero)), [
        ManifestProblem.priceNotPositive,
      ]);
      expect(
        deploy(AgentManifestDraft()),
        contains(
          ManifestProblem.priceMissing,
        ),
      );
    });

    test('model: allowed, outside the allowlist, disabled and unknown', () {
      ModelId m(String provider, String id) =>
          ModelId(provider: provider, id: id);
      expect(deploy(complete(model: m('anthropic', 'claude-x'))), isEmpty);
      expect(deploy(complete(model: m('workers-ai', 'other'))), [
        ManifestProblem.modelNotAllowed,
      ]);
      for (final provider in ['openai', 'acme']) {
        expect(deploy(complete(model: m(provider, 'x'))), [
          ManifestProblem.modelProviderNotEnabled,
        ], reason: provider);
      }
      expect(
        deploy(AgentManifestDraft()),
        contains(
          ManifestProblem.modelMissing,
        ),
      );
    });

    test('a draft does not check the model policy', () {
      expect(
        complete(
          model: ModelId(provider: 'acme', id: 'x'),
        ).model,
        isNotNull,
      );
    });
  });

  group('I26 Draft tolerance', () {
    test('an empty draft is accepted', () {
      expect(AgentManifestDraft().name, isNull);
    });

    test('texts below their minimum are accepted', () {
      final d = AgentManifestDraft(
        name: 'a',
        description: 'abc',
        systemPrompt: 'short',
      );
      expect(d.name, 'a');
    });

    test('values above a maximum are rejected, all at once', () {
      expect(
        () => AgentManifestDraft(
          name: runes(49),
          systemPrompt: runes(8001),
          inputMaxChars: 8001,
          outputMaxChars: 16001,
        ),
        problems([
          ManifestProblem.nameTooLong,
          ManifestProblem.systemPromptTooLong,
          ManifestProblem.inputMaxCharsTooHigh,
          ManifestProblem.outputMaxCharsTooHigh,
        ]),
      );
    });
  });

  group('I32 Deploy', () {
    test('a complete draft becomes a version 1 manifest', () {
      final m = complete().validate(policy, ManifestVersion.first);
      expect(m.version, ManifestVersion.first);
      expect(m.schema, 'puls3.agent-manifest/v1');
      expect(m.name, 'Copy Forge');
      expect(m.model, llama);
      expect(m.price, UsdcAmount.stroops(3000000));
    });

    test('an empty draft lists one missing problem per required field', () {
      expect(
        () => AgentManifestDraft().validate(policy, ManifestVersion.first),
        problems([
          ManifestProblem.nameMissing,
          ManifestProblem.descriptionMissing,
          ManifestProblem.skillsMissing,
          ManifestProblem.modelMissing,
          ManifestProblem.systemPromptMissing,
          ManifestProblem.inputMissing,
          ManifestProblem.outputMissing,
          ManifestProblem.priceMissing,
        ]),
      );
    });

    test('six problems come at once, in field order, and are stable', () {
      AgentManifest bad() => AgentManifest.fromJson(
        draftDoc()
          ..['version'] = 1
          ..['name'] = 'ab'
          ..['description'] = 'short'
          ..['skills'] = []
          ..['model'] = {'provider': 'workers-ai', 'id': 'other'}
          ..['input'] = {'type': 'text', 'max_chars': 0}
          ..['price'] = {'asset': 'USDC', 'amount': 0},
        policy,
      );
      const expected = [
        ManifestProblem.nameTooShort,
        ManifestProblem.descriptionTooShort,
        ManifestProblem.skillsMissing,
        ManifestProblem.modelNotAllowed,
        ManifestProblem.inputMaxCharsTooLow,
        ManifestProblem.priceNotPositive,
      ];
      expect(bad, problems(expected));
      expect(bad, problems(expected));
    });

    test('the same input gives equal manifests', () {
      final a = complete().validate(policy, ManifestVersion.first);
      final b = complete().validate(policy, ManifestVersion.first);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(
        a,
        isNot(complete(name: 'Other').validate(policy, ManifestVersion.first)),
      );
      expect(a, isNot(complete().validate(policy, ManifestVersion(2))));
    });

    test('skills and tags cannot be changed afterwards', () {
      final tagged = Skill(id: 'rewrite', name: 'Rewrite', tags: ['copy']);
      final m = complete(
        skills: [tagged],
      ).validate(policy, ManifestVersion.first);
      expect(() => m.skills.add(skill('x')), throwsUnsupportedError);
      expect(() => m.skills.first.tags.add('x'), throwsUnsupportedError);
    });

    test('toDraft has no version and leaves the manifest alone', () {
      final m = complete().validate(policy, ManifestVersion(3));
      final d = m.toDraft();
      expect(d.name, m.name);
      expect(d.skills, m.skills);
      expect(d.price, m.price);
      expect(d.validate(policy, m.version.next()).version, ManifestVersion(4));
      expect(m.version, ManifestVersion(3));
    });
  });

  group('InvalidManifest', () {
    test('carries the problems in order with a readable message', () {
      final e = InvalidManifest([
        ManifestProblem.nameMissing,
        ManifestProblem.priceMissing,
      ]);
      expect(e.problems, [
        ManifestProblem.nameMissing,
        ManifestProblem.priceMissing,
      ]);
      expect(e.message, contains('name is required'));
      expect(e.message, contains('price is required'));
      expect(e.message, isNot(contains('nameMissing')));
    });

    test('every problem has its own readable text', () {
      final texts = {
        for (final p in ManifestProblem.values) InvalidManifest([p]).message: p,
      };
      expect(texts.length, ManifestProblem.values.length);
      for (final p in ManifestProblem.values) {
        expect(InvalidManifest([p]).message, isNot(contains(p.name)));
      }
    });

    test('problems list is unmodifiable', () {
      final e = InvalidManifest([ManifestProblem.nameMissing]);
      expect(
        () => e.problems.add(ManifestProblem.priceMissing),
        throwsA(anything),
      );
    });

    test('rejects an empty list', () {
      expect(() => InvalidManifest([]), throwsArgumentError);
    });
  });

  group('Hardening: runes, equality, aliasing, deploy edges', () {
    const emoji = '\u{1F600}';
    String emojis(int n) => emoji * n;

    test('name counts runes, not UTF-16 units', () {
      expect(emojis(2).length, 4);
      expect(deploy(complete(name: emojis(2))), [ManifestProblem.nameTooShort]);
      expect(deploy(complete(name: emojis(3))), isEmpty);
      expect(deploy(complete(name: emojis(25))), isEmpty);
      expect(deploy(complete(name: emojis(48))), isEmpty);
      expect(
        () => complete(name: emojis(49)),
        problems([ManifestProblem.nameTooLong]),
      );
    });

    test('description counts runes, not UTF-16 units', () {
      expect(deploy(complete(description: emojis(5))), [
        ManifestProblem.descriptionTooShort,
      ]);
      expect(deploy(complete(description: emojis(10))), isEmpty);
      expect(deploy(complete(description: emojis(280))), isEmpty);
      expect(
        () => complete(description: emojis(281)),
        problems([ManifestProblem.descriptionTooLong]),
      );
    });

    test('systemPrompt counts runes, not UTF-16 units', () {
      expect(deploy(complete(systemPrompt: emojis(10))), [
        ManifestProblem.systemPromptTooShort,
      ]);
      expect(deploy(complete(systemPrompt: emojis(20))), isEmpty);
      expect(deploy(complete(systemPrompt: emojis(8000))), isEmpty);
      expect(
        () => complete(systemPrompt: emojis(8001)),
        problems([ManifestProblem.systemPromptTooLong]),
      );
    });

    Skill tagged({
      String id = 'rewrite',
      String name = 'Rewrite',
      String description = 'Rewrites',
      List<String> tags = const ['copy'],
    }) => Skill(id: id, name: name, description: description, tags: tags);

    AgentManifest build({
      int version = 1,
      String name = 'Copy Forge',
      String description = 'Rewrites marketing copy.',
      List<Skill>? skills,
      ModelId? model,
      String systemPrompt = 'You rewrite copy in a clear voice.',
      int inputMaxChars = 4000,
      OutputType outputType = OutputType.markdown,
      int outputMaxChars = 8000,
      int price = 3000000,
    }) => AgentManifestDraft(
      name: name,
      description: description,
      skills: skills ?? [tagged()],
      model: model ?? llama,
      systemPrompt: systemPrompt,
      inputType: InputType.text,
      inputMaxChars: inputMaxChars,
      outputType: outputType,
      outputMaxChars: outputMaxChars,
      price: UsdcAmount.stroops(price),
    ).validate(policy, ManifestVersion(version));

    test('equal manifests have equal hash codes', () {
      expect(build(), build());
      expect(build().hashCode, build().hashCode);
    });

    test('a manifest differing in one field only is not equal', () {
      final base = build();
      final variants = <String, AgentManifest>{
        'version': build(version: 2),
        'name': build(name: 'Other Name'),
        'description': build(description: 'Rewrites other copy.'),
        'skill id': build(skills: [tagged(id: 'other')]),
        'skill name': build(skills: [tagged(name: 'Other')]),
        'skill description': build(skills: [tagged(description: 'Different')]),
        'skill tags': build(
          skills: [
            tagged(tags: ['other']),
          ],
        ),
        'skill tag count': build(
          skills: [
            tagged(tags: ['copy', 'more']),
          ],
        ),
        'skill count': build(skills: [tagged(), skill('second')]),
        'model': build(
          model: ModelId(provider: 'anthropic', id: 'x'),
        ),
        'systemPrompt': build(systemPrompt: 'You rewrite copy differently.'),
        'inputMaxChars': build(inputMaxChars: 4001),
        'outputType': build(outputType: OutputType.text),
        'outputMaxChars': build(outputMaxChars: 8001),
        'price': build(price: 3000001),
      };
      variants.forEach((field, other) {
        expect(base == other, isFalse, reason: field);
        expect(other == base, isFalse, reason: field);
      });
    });

    test(
      'changing the original skills list after building changes nothing',
      () {
        final original = [skill('a')];
        final draft = complete(skills: original);
        final manifest = draft.validate(policy, ManifestVersion.first);
        final expected = complete(
          skills: [skill('a')],
        ).validate(policy, ManifestVersion.first);

        original
          ..add(skill('b'))
          ..add(skill('c'));
        expect(draft.skills!.map((s) => s.id), ['a']);
        expect(manifest.skills.map((s) => s.id), ['a']);
        expect(manifest, expected);

        original.clear();
        expect(draft.skills!.map((s) => s.id), ['a']);
        expect(manifest.skills.map((s) => s.id), ['a']);
        expect(draft.problemsForDeploy(policy), isEmpty);
        expect(manifest, expected);
      },
    );

    test('changing the list after validate leaves the manifest alone', () {
      final original = [skill('a')];
      final draft = complete(skills: original);
      final manifest = draft.validate(policy, ManifestVersion.first);
      original.add(skill('b'));
      expect(draft.validate(policy, ManifestVersion.first), manifest);
      expect(manifest.skills, hasLength(1));
    });

    test('a draft skills list cannot be changed', () {
      final draft = complete();
      expect(() => draft.skills!.add(skill('x')), throwsUnsupportedError);
    });

    test('input or output type without a max is missing on deploy', () {
      final full = complete();
      final noInputMax = AgentManifestDraft(
        name: full.name,
        description: full.description,
        skills: full.skills,
        model: full.model,
        systemPrompt: full.systemPrompt,
        inputType: InputType.text,
        outputType: OutputType.markdown,
        outputMaxChars: 8000,
        price: full.price,
      );
      expect(deploy(noInputMax), [ManifestProblem.inputMissing]);
      final noOutputMax = AgentManifestDraft(
        name: full.name,
        description: full.description,
        skills: full.skills,
        model: full.model,
        systemPrompt: full.systemPrompt,
        inputType: InputType.text,
        inputMaxChars: 4000,
        outputType: OutputType.markdown,
        price: full.price,
      );
      expect(deploy(noOutputMax), [ManifestProblem.outputMissing]);
    });

    test('toDraft then validate gives back an equal manifest', () {
      final m = build();
      final again = m.toDraft().validate(policy, m.version);
      expect(again, m);
      expect(again.hashCode, m.hashCode);
    });

    test('a whitespace-only systemPrompt is missing on deploy only', () {
      final d = complete(systemPrompt: ' \n\t ');
      expect(d.systemPrompt, ' \n\t ');
      expect(deploy(d), [ManifestProblem.systemPromptMissing]);
      expect(
        () => d.validate(policy, ManifestVersion.first),
        problems([ManifestProblem.systemPromptMissing]),
      );
    });
  });
  group('Draft JSON', () {
    test('parses the wire shape into the Dart fields', () {
      final d = AgentManifestDraft.fromJson(draftDoc());
      expect(d.name, 'Copy Forge');
      expect(d.skills!.single.id, 'rewrite');
      expect(d.skills!.single.tags, ['copy']);
      expect(d.model, llama);
      expect(d.systemPrompt, 'You rewrite copy in a clear voice.');
      expect(d.inputType, InputType.text);
      expect(d.inputMaxChars, 4000);
      expect(d.outputType, OutputType.markdown);
      expect(d.outputMaxChars, 8000);
      expect(d.price, UsdcAmount.stroops(3000000));
      expect(deploy(d), isEmpty);
    });

    test('S4 wrong types become problems, never exceptions', () {
      expect(
        () => AgentManifestDraft.fromJson(
          draftDoc()
            ..['name'] = 7
            ..['description'] = true
            ..['skills'] = 'rewrite'
            ..['model'] = 'x'
            ..['system_prompt'] = []
            ..['input'] = 3
            ..['output'] = {'type': 'markdown', 'max_chars': '8000'}
            ..['price'] = {'asset': 'USDC', 'amount': '3000000'},
        ),
        problems([
          ManifestProblem.nameMalformed,
          ManifestProblem.descriptionMalformed,
          ManifestProblem.skillsMalformed,
          ManifestProblem.modelMalformed,
          ManifestProblem.systemPromptMalformed,
          ManifestProblem.inputMalformed,
          ManifestProblem.outputMalformed,
          ManifestProblem.priceMalformed,
        ]),
      );
    });

    test('S4 a float or out-of-range price amount is malformed', () {
      for (final amount in [1.5, double.nan, -1, UsdcAmount.maxStroops + 1]) {
        expect(
          () => AgentManifestDraft.fromJson(
            draftDoc()..['price'] = {'asset': 'USDC', 'amount': amount},
          ),
          problems([ManifestProblem.priceMalformed]),
          reason: '$amount',
        );
      }
    });

    test('a non-object is notAnObject', () {
      for (final value in [null, 'x', 3, <Object?>[]]) {
        expect(
          () => AgentManifestDraft.fromJson(value),
          problems([ManifestProblem.notAnObject]),
          reason: '$value',
        );
      }
    });

    test('S24 tools is a manifest key now (ADR-0006 D2)', () {
      final d = AgentManifestDraft.fromJson(draftDoc()..['tools'] = []);
      expect(d.tools, isEmpty);
    });

    test('a version in a draft is versionInDraft', () {
      expect(
        () => AgentManifestDraft.fromJson(draftDoc()..['version'] = 1),
        problems([ManifestProblem.versionInDraft]),
      );
    });

    test('S19/S32 unknown keys are rejected at every level', () {
      final cases = <String, void Function(Map<String, Object?>)>{
        'top': (d) => d['credential'] = 'x',
        'skill': (d) => ((d['skills']! as List).first as Map)['x'] = 1,
        'model': (d) => (d['model']! as Map)['api_key'] = 'sk',
        'input': (d) => (d['input']! as Map)['x'] = 1,
        'output': (d) => (d['output']! as Map)['x'] = 1,
        'price': (d) => (d['price']! as Map)['x'] = 1,
        'schema in a draft': (d) => d['schema'] = 'puls3.agent-manifest/v1',
      };
      cases.forEach((label, mutate) {
        final doc = draftDoc();
        mutate(doc);
        expect(
          () => AgentManifestDraft.fromJson(doc),
          problems([ManifestProblem.unknownKey]),
          reason: label,
        );
      });
    });

    test('S14 per-skill problems arrive through JSON', () {
      final doc = draftDoc()
        ..['skills'] = [
          {'id': 'Not Kebab', 'name': 'Fine'},
          {'id': 'ok-id', 'name': ''},
        ];
      expect(
        () => AgentManifestDraft.fromJson(doc),
        problems([
          ManifestProblem.skillIdNotKebabCase,
          ManifestProblem.skillNameLength,
        ]),
      );
    });

    test('skill items of the wrong type are skillsMalformed', () {
      final bad = <List<Object?>>[
        ['x'],
        [
          {'id': 3, 'name': 'A'},
        ],
        [
          {'id': 'a', 'name': 'A', 'tags': 'x'},
        ],
        [
          {
            'id': 'a',
            'name': 'A',
            'tags': [1],
          },
        ],
        [
          {'id': 'a', 'name': 'A', 'description': 1},
        ],
      ];
      for (final skills in bad) {
        expect(
          () => AgentManifestDraft.fromJson(draftDoc()..['skills'] = skills),
          problems([ManifestProblem.skillsMalformed]),
          reason: '$skills',
        );
      }
    });

    test('unsupported input/output types and assets are named', () {
      expect(
        () => AgentManifestDraft.fromJson(
          draftDoc()
            ..['input'] = {'type': 'image', 'max_chars': 1}
            ..['output'] = {'type': 'html', 'max_chars': 1}
            ..['price'] = {'asset': 'XLM', 'amount': 1},
        ),
        problems([
          ManifestProblem.inputTypeUnsupported,
          ManifestProblem.outputTypeUnsupported,
          ManifestProblem.priceAssetUnsupported,
        ]),
      );
    });

    test('a malformed model is modelMalformed', () {
      final bad = <Map<String, Object?>>[
        {'provider': 'Bad Name', 'id': 'x'},
        {'provider': 'a'},
        {'provider': 1, 'id': 'x'},
      ];
      for (final model in bad) {
        expect(
          () => AgentManifestDraft.fromJson(draftDoc()..['model'] = model),
          problems([ManifestProblem.modelMalformed]),
          reason: '$model',
        );
      }
    });

    test('draft rules still apply: above-maximum is rejected', () {
      expect(
        () => AgentManifestDraft.fromJson(
          draftDoc()..['input'] = {'type': 'text', 'max_chars': 8001},
        ),
        problems([ManifestProblem.inputMaxCharsTooHigh]),
      );
    });

    test('S31 a partial draft round-trips with the same fields set', () {
      final partial = AgentManifestDraft(
        name: 'Copy Forge',
        inputType: InputType.text,
        price: UsdcAmount.stroops(5),
      );
      final json = partial.toJson();
      expect(json, {
        'name': 'Copy Forge',
        'input': {'type': 'text'},
        'price': {'asset': 'USDC', 'amount': 5},
      });
      final again = AgentManifestDraft.fromJson(json);
      expect(again.name, 'Copy Forge');
      expect(again.inputType, InputType.text);
      expect(again.inputMaxChars, isNull);
      expect(again.price, UsdcAmount.stroops(5));
      expect(again.skills, isNull);
      expect(again.model, isNull);
      expect(again.toJson(), json);
      expect(AgentManifestDraft().toJson(), isEmpty);
    });

    test('toJson is the snake_case wire shape and never has a version', () {
      expect(complete().toJson(), {
        'name': 'Copy Forge',
        'description': 'Rewrites marketing copy.',
        'skills': [
          {'id': 'rewrite', 'name': 'Rewrite', 'description': '', 'tags': []},
        ],
        'model': {
          'provider': 'workers-ai',
          'id': '@cf/meta/llama-3.3-70b-instruct-fp8-fast',
        },
        'system_prompt': 'You rewrite copy in a clear voice.',
        'input': {'type': 'text', 'max_chars': 4000},
        'output': {'type': 'markdown', 'max_chars': 8000},
        'price': {'asset': 'USDC', 'amount': 3000000},
      });
    });
  });

  group('JSON edge cases', () {
    AgentManifest deployed() =>
        complete().validate(policy, ManifestVersion.first);

    List<Object?> skills(int n) => [
      for (var i = 0; i < n; i++) {'id': 'skill-$i', 'name': 'Skill $i'},
    ];

    test('skillsTooMany through JSON', () {
      expect(
        () => AgentManifestDraft.fromJson(draftDoc()..['skills'] = skills(6)),
        problems([ManifestProblem.skillsTooMany]),
      );
      expect(
        AgentManifestDraft.fromJson(draftDoc()..['skills'] = skills(5)).skills,
        hasLength(5),
      );
    });

    test('skillIdDuplicate through JSON', () {
      expect(
        () => AgentManifestDraft.fromJson(
          draftDoc()
            ..['skills'] = [
              {'id': 'same', 'name': 'A'},
              {'id': 'same', 'name': 'B'},
            ],
        ),
        problems([ManifestProblem.skillIdDuplicate]),
      );
    });

    test('tools below the top level is an unknown key', () {
      final cases = <String, void Function(Map<String, Object?>)>{
        'skill': (d) => ((d['skills']! as List).first as Map)['tools'] = 'x',
        'model': (d) => (d['model']! as Map)['tools'] = 'x',
        'input': (d) => (d['input']! as Map)['tools'] = 'x',
        'output': (d) => (d['output']! as Map)['tools'] = 'x',
        'price': (d) => (d['price']! as Map)['tools'] = 'x',
      };
      cases.forEach((label, mutate) {
        final doc = draftDoc();
        mutate(doc);
        expect(
          () => AgentManifestDraft.fromJson(doc),
          problems([ManifestProblem.unknownKey]),
          reason: label,
        );
      });
    });

    test('a non-string schema is schemaUnsupported', () {
      for (final schema in <Object?>[
        3,
        true,
        <Object?>[],
        <String, Object?>{},
      ]) {
        expect(
          () => AgentManifest.fromJson(
            deployed().toJson()..['schema'] = schema,
            policy,
          ),
          problems([ManifestProblem.schemaUnsupported]),
          reason: '$schema',
        );
      }
    });

    test('a null skill item is skillsMalformed', () {
      expect(
        () => AgentManifestDraft.fromJson(draftDoc()..['skills'] = [null]),
        problems([ManifestProblem.skillsMalformed]),
      );
    });

    test('JSON null counts as absent in a draft', () {
      final d = AgentManifestDraft.fromJson(
        {
          for (final key in draftDoc().keys) key: null,
        }..remove('version'),
      );
      expect(d.toJson(), isEmpty);
    });

    test('JSON null counts as absent in a manifest', () {
      final doc = <String, Object?>{
        for (final key in draftDoc().keys) key: null,
        'version': 1,
      };
      expect(
        () => AgentManifest.fromJson(doc, policy),
        problems([
          ManifestProblem.nameMissing,
          ManifestProblem.descriptionMissing,
          ManifestProblem.skillsMissing,
          ManifestProblem.modelMissing,
          ManifestProblem.systemPromptMissing,
          ManifestProblem.inputMissing,
          ManifestProblem.outputMissing,
          ManifestProblem.priceMissing,
        ]),
      );
    });

    test('a null version in a draft is versionInDraft', () {
      expect(
        () => AgentManifestDraft.fromJson(draftDoc()..['version'] = null),
        problems([ManifestProblem.versionInDraft]),
      );
    });

    test('several unknown keys give a single unknownKey', () {
      expect(
        () => AgentManifestDraft.fromJson(
          draftDoc()
            ..['a'] = 1
            ..['b'] = 2
            ..['model'] = {'provider': 'workers-ai', 'id': 'x', 'c': 3},
        ),
        problems([ManifestProblem.unknownKey]),
      );
    });

    test('a manifest root that is null or a list is notAnObject', () {
      for (final root in <Object?>[null, <Object?>[], 'x', 3]) {
        expect(
          () => AgentManifest.fromJson(root, policy),
          problems([ManifestProblem.notAnObject]),
          reason: '$root',
        );
      }
    });

    test('max_chars beyond the exact integer range is malformed', () {
      for (final huge in <Object?>[ManifestVersion.maxValue + 2, 1e30]) {
        expect(
          () => AgentManifestDraft.fromJson(
            draftDoc()..['input'] = {'type': 'text', 'max_chars': huge},
          ),
          problems([ManifestProblem.inputMalformed]),
          reason: '$huge',
        );
      }
    });

    test('max_chars given as text is malformed in a manifest', () {
      expect(
        () => AgentManifest.fromJson(
          deployed().toJson()..['output'] = {'type': 'text', 'max_chars': '1'},
          policy,
        ),
        problems([ManifestProblem.outputMalformed]),
      );
    });

    test('integral numbers are integers, as on the web', () {
      final d = AgentManifestDraft.fromJson(
        draftDoc()
          ..['input'] = {'type': 'text', 'max_chars': 4000.0}
          ..['price'] = {'asset': 'USDC', 'amount': 3000000.0},
      );
      expect(d.inputMaxChars, 4000);
      expect(d.price, UsdcAmount.stroops(3000000));
      final m = AgentManifest.fromJson(
        deployed().toJson()..['version'] = 2.0,
        policy,
      );
      expect(m.version, ManifestVersion(2));
    });

    test('non-integral or non-finite numbers are malformed', () {
      for (final n in <double>[3.5, double.nan, double.infinity]) {
        expect(
          () => AgentManifestDraft.fromJson(
            draftDoc()..['output'] = {'type': 'text', 'max_chars': n},
          ),
          problems([ManifestProblem.outputMalformed]),
          reason: '$n',
        );
      }
    });

    test('problems follow field order across parse and rule problems', () {
      // name breaks a rule (too short), description is the wrong type and the
      // price is zero: field order, not all parse problems then all rules.
      expect(
        () => AgentManifest.fromJson(
          deployed().toJson()
            ..['name'] = 'ab'
            ..['description'] = 5
            ..['price'] = {'asset': 'USDC', 'amount': 0},
          policy,
        ),
        problems([
          ManifestProblem.nameTooShort,
          ManifestProblem.descriptionMalformed,
          ManifestProblem.priceNotPositive,
        ]),
      );
    });
  });

  group('Manifest JSON', () {
    AgentManifest deployed([int version = 1]) =>
        complete().validate(policy, ManifestVersion(version));

    test('toJson adds schema and version to the draft document', () {
      final json = deployed(3).toJson();
      expect(json['schema'], 'puls3.agent-manifest/v1');
      expect(json['version'], 3);
      expect(
        Map.of(json)
          ..remove('schema')
          ..remove('version'),
        complete().toJson(),
      );
    });

    test('S30 a manifest round-trips in every field', () {
      final m = deployed(7);
      expect(AgentManifest.fromJson(m.toJson(), policy), m);
    });

    test('schema is optional on input but must match when present', () {
      final doc = deployed().toJson()..remove('schema');
      expect(AgentManifest.fromJson(doc, policy), deployed());
    });

    test('S33 a wrong schema is schemaUnsupported', () {
      expect(
        () => AgentManifest.fromJson(
          deployed().toJson()..['schema'] = 'puls3.agent-manifest/v2',
          policy,
        ),
        problems([ManifestProblem.schemaUnsupported]),
      );
    });

    test('a missing or invalid version is versionInvalid', () {
      for (final version in [
        null,
        0,
        -1,
        1.5,
        '1',
        ManifestVersion.maxValue + 1,
      ]) {
        final doc = deployed().toJson()..['version'] = version;
        expect(
          () => AgentManifest.fromJson(doc, policy),
          problems([ManifestProblem.versionInvalid]),
          reason: '$version',
        );
      }
    });

    test('deploy rules apply: a partial document lists what is missing', () {
      expect(
        () => AgentManifest.fromJson({'version': 1}, policy),
        problems([
          ManifestProblem.nameMissing,
          ManifestProblem.descriptionMissing,
          ManifestProblem.skillsMissing,
          ManifestProblem.modelMissing,
          ManifestProblem.systemPromptMissing,
          ManifestProblem.inputMissing,
          ManifestProblem.outputMissing,
          ManifestProblem.priceMissing,
        ]),
      );
    });

    test('a malformed field is reported once, not also as missing', () {
      expect(
        () => AgentManifest.fromJson(
          deployed().toJson()
            ..['name'] = 5
            ..['skills'] = [
              {'id': 'Bad Id', 'name': 'A'},
            ],
          policy,
        ),
        problems([
          ManifestProblem.nameMalformed,
          ManifestProblem.skillIdNotKebabCase,
        ]),
      );
    });

    test('S24/S19 credentials and empty tools are rejected in a manifest '
        'too', () {
      expect(
        () => AgentManifest.fromJson(
          deployed().toJson()
            ..['tools'] = []
            ..['credential'] = 'sk',
          policy,
        ),
        problems([ManifestProblem.unknownKey, ManifestProblem.toolsEmpty]),
      );
    });

    test('a non-object is notAnObject', () {
      expect(
        () => AgentManifest.fromJson('x', policy),
        problems([ManifestProblem.notAnObject]),
      );
    });

    test('the model policy applies to parsed manifests', () {
      final doc = deployed().toJson()
        ..['model'] = {'provider': 'openai', 'id': 'gpt'};
      expect(
        () => AgentManifest.fromJson(doc, policy),
        problems([ManifestProblem.modelProviderNotEnabled]),
      );
    });
  });

  group('Canonical JSON', () {
    AgentManifest manifest({String? name, ModelId? model}) => complete(
      name: name,
      model: model,
      skills: [skill('zeta'), skill('alpha')],
    ).validate(policy, ManifestVersion.first);

    void expectSorted(Object? node) {
      if (node is Map) {
        final keys = node.keys.cast<String>().toList();
        expect(keys, [...keys]..sort());
        node.values.forEach(expectSorted);
      } else if (node is List) {
        node.forEach(expectSorted);
      }
    }

    Object? reversed(Object? node) => switch (node) {
      Map() => {
        for (final k in node.keys.toList().reversed) k: reversed(node[k]),
      },
      List() => [for (final e in node) reversed(e)],
      _ => node,
    };

    test('S34 has no whitespace outside strings and sorts every level', () {
      final text = manifest().toCanonicalJson();
      final withoutStrings = text.replaceAll(RegExp(r'"(?:[^"\\]|\\.)*"'), '');
      expect(withoutStrings, isNot(matches(RegExp(r'\s'))));
      expectSorted(jsonDecode(text));
      expect(
        text.indexOf('"description"'),
        lessThan(text.indexOf('"input"')),
      );
      expect(text.indexOf('"schema"'), lessThan(text.indexOf('"skills"')));
      expect(text.indexOf('"amount"'), lessThan(text.indexOf('"asset"')));
    });

    test('array order is preserved', () {
      final text = manifest().toCanonicalJson();
      expect(text.indexOf('"zeta"'), lessThan(text.indexOf('"alpha"')));
    });

    test('S35 key order and spacing of the input do not matter', () {
      final json = manifest().toJson();
      final shuffled = jsonDecode(
        const JsonEncoder.withIndent('  ').convert(reversed(json)),
      );
      expect(
        AgentManifest.fromJson(shuffled, policy).toCanonicalJson(),
        manifest().toCanonicalJson(),
      );
    });

    test('S36 non-ASCII text is kept and encodes as UTF-8', () {
      final text = manifest(name: 'Café \u{1F600}').toCanonicalJson();
      expect(text, contains('Café \u{1F600}'));
      final decoded = jsonDecode(utf8.decode(utf8.encode(text))) as Map;
      expect(decoded['name'], 'Café \u{1F600}');
    });

    test('S37 a one-field edit changes the bytes', () {
      final other = manifest(
        model: ModelId(provider: 'anthropic', id: 'claude-sonnet-5'),
      );
      expect(other.toCanonicalJson(), isNot(manifest().toCanonicalJson()));
      expect(manifest().toCanonicalJson(), manifest().toCanonicalJson());
    });

    test('canonicalJson rejects non-integral numbers with StateError', () {
      for (final value in <Object?>[
        1.5,
        double.nan,
        double.infinity,
        double.negativeInfinity,
        1e30,
        {'a': 1.5},
        [
          1,
          {
            'b': [2.5],
          },
        ],
      ]) {
        expect(() => canonicalJson(value), throwsStateError, reason: '$value');
      }
    });

    test('canonicalJson rejects an int beyond +-(2^53-1) with StateError', () {
      // On the web every integral double is an int, so 1e30 reaches this
      // branch there; on the VM this exercises it directly.
      for (final value in <Object?>[
        9007199254740992,
        -9007199254740992,
        {'a': 9007199254740992},
      ]) {
        expect(() => canonicalJson(value), throwsStateError, reason: '$value');
      }
      expect(canonicalJson(9007199254740991), '9007199254740991');
      expect(canonicalJson(-9007199254740991), '-9007199254740991');
    });

    test('canonicalJson writes an integral double as an integer', () {
      // On the web 3.0 and 3 are the same value, so both must give "3".
      expect(canonicalJson(3.0), '3');
      expect(
        canonicalJson({
          'a': -2.0,
          'b': [0.0],
        }),
        '{"a":-2,"b":[0]}',
      );
    });

    test('canonicalJson rejects non-string map keys with StateError', () {
      for (final value in <Object?>[
        {1: 'a'},
        {
          'a': {null: 1},
        },
        [
          {2.5: 'x'},
        ],
      ]) {
        expect(() => canonicalJson(value), throwsStateError, reason: '$value');
      }
    });

    test('canonicalJson encodes integers, strings, bools and null', () {
      expect(
        canonicalJson({
          'b': [1, null, true, 'x'],
          'a': -2,
        }),
        '{"a":-2,"b":[1,null,true,"x"]}',
      );
    });
  });

  group('Subcontract opt-in (ADR-0011 D8)', () {
    Map<String, Object?> withSubcontract(Object? subcontract) => {
      ...draftDoc(),
      'subcontract': subcontract,
    };
    Map<String, Object?> manifestDoc(Map<String, Object?> draft) => {
      'schema': AgentManifest.schemaId,
      'version': 1,
      ...draft,
    };
    const optIn = {'max_children': 2, 'suggested_reserve': 1000000};

    test('the value object keeps a positive child count and a reserve', () {
      final s = SubcontractOptIn(maxChildren: 3, suggestedReserve: 0);
      expect(s.maxChildren, 3);
      expect(s.suggestedReserve, 0);
      expect(s, SubcontractOptIn(maxChildren: 3, suggestedReserve: 0));
      expect(
        s.hashCode,
        SubcontractOptIn(maxChildren: 3, suggestedReserve: 0).hashCode,
      );
      expect(s, isNot(SubcontractOptIn(maxChildren: 2, suggestedReserve: 0)));
    });

    test('the value object rejects fewer than one child or a negative '
        'reserve', () {
      for (final (children, reserve) in [(0, 0), (-1, 0), (1, -1)]) {
        expect(
          () => SubcontractOptIn(
            maxChildren: children,
            suggestedReserve: reserve,
          ),
          problems([ManifestProblem.subcontractInvalid]),
          reason: '($children, $reserve)',
        );
      }
    });

    test('a draft without it has no subcontract and no wire key', () {
      final d = AgentManifestDraft.fromJson(draftDoc());
      expect(d.subcontract, isNull);
      expect(d.toJson().containsKey('subcontract'), isFalse);
      expect(d.toJson(), draftDoc());
    });

    test('a draft parses it and writes it back', () {
      final d = AgentManifestDraft.fromJson(withSubcontract(optIn));
      expect(
        d.subcontract,
        SubcontractOptIn(maxChildren: 2, suggestedReserve: 1000000),
      );
      expect(d.toJson(), withSubcontract(optIn));
    });

    test('the manifest keeps it through validate, toDraft and equality', () {
      final m = AgentManifestDraft.fromJson(
        withSubcontract(optIn),
      ).validate(policy, ManifestVersion.first);
      expect(m.subcontract?.maxChildren, 2);
      expect(m.toDraft().subcontract, m.subcontract);
      final plain = AgentManifestDraft.fromJson(
        draftDoc(),
      ).validate(policy, ManifestVersion.first);
      expect(m, isNot(plain));
      expect(
        AgentManifest.fromJson(manifestDoc(withSubcontract(optIn)), policy),
        m,
      );
    });

    test('it is in the canonical form and changes it', () {
      final plain = AgentManifest.fromJson(manifestDoc(draftDoc()), policy);
      final opted = AgentManifest.fromJson(
        manifestDoc(withSubcontract(optIn)),
        policy,
      );
      expect(
        opted.toCanonicalJson(),
        contains(
          '"subcontract":{"max_children":2,"suggested_reserve":1000000}',
        ),
      );
      expect(opted.toCanonicalJson(), isNot(plain.toCanonicalJson()));
      expect(plain.toCanonicalJson(), isNot(contains('subcontract')));
    });

    test('a manifest without it keeps its canonical bytes', () {
      // Pinned before the field existed: the workers-ai reference example.
      const pinned =
          '{"description":"Summarizes long text into a short brief with the '
          'key points.","input":{"max_chars":6000,"type":"text"},"model":'
          '{"id":"@cf/meta/llama-3.3-70b-instruct-fp8-fast","provider":'
          '"workers-ai"},"name":"Brief Bot","output":{"max_chars":2000,'
          '"type":"markdown"},"price":{"amount":1000000,"asset":"USDC"},'
          '"schema":"puls3.agent-manifest/v1","skills":[{"description":'
          '"Turns a long text into five bullet points.","id":"summarize",'
          '"name":"Summarize","tags":["summary","writing"]}],"system_prompt":'
          '"You are Brief Bot. The user gives you a long text. Reply with at '
          'most five bullet points that capture its key points, in the '
          'language of the text. Do not add facts that the text does not '
          'state.","version":1}';
      final packageRoot = File.fromUri(
        Isolate.resolvePackageUriSync(
          Uri.parse('package:puls3_domain/puls3_domain.dart'),
        )!,
      ).parent.parent.path;
      final doc = jsonDecode(
        File(
          '$packageRoot/../docs/architecture/examples/'
          'agent-manifest.workers-ai.example.json',
        ).readAsStringSync(),
      );
      final canonical = AgentManifest.fromJson(doc, policy).toCanonicalJson();
      expect(canonical, pinned);
      expect(utf8.encode(canonical), utf8.encode(pinned));
    });

    test('a malformed value is one subcontract problem', () {
      for (final bad in <Object?>[
        'yes',
        2,
        <Object?>[],
        {'max_children': 2},
        {'suggested_reserve': 0},
        {'max_children': '2', 'suggested_reserve': 0},
        {'max_children': 2, 'suggested_reserve': 1.5},
      ]) {
        expect(
          () => AgentManifestDraft.fromJson(withSubcontract(bad)),
          problems([ManifestProblem.subcontractMalformed]),
          reason: '$bad',
        );
      }
    });

    test('an unknown key inside it is an unknown key', () {
      expect(
        () => AgentManifestDraft.fromJson(
          withSubcontract({...optIn, 'max_depth': 3}),
        ),
        problems([ManifestProblem.unknownKey]),
      );
    });

    test('out-of-range values are invalid in a draft and a manifest', () {
      for (final bad in [
        {'max_children': 0, 'suggested_reserve': 0},
        {'max_children': 1, 'suggested_reserve': -1},
      ]) {
        expect(
          () => AgentManifestDraft.fromJson(withSubcontract(bad)),
          problems([ManifestProblem.subcontractInvalid]),
          reason: '$bad',
        );
        expect(
          () => AgentManifest.fromJson(
            manifestDoc(withSubcontract(bad)),
            policy,
          ),
          problems([ManifestProblem.subcontractInvalid]),
          reason: '$bad',
        );
      }
    });

    test('an explicit null is the same as no opt-in', () {
      final d = AgentManifestDraft.fromJson(withSubcontract(null));
      expect(d.subcontract, isNull);
      expect(d.toJson().containsKey('subcontract'), isFalse);
    });
  });

  group('Tools (ADR-0006 D2)', () {
    Map<String, Object?> withTools(Object? tools, [Object? budget]) => {
      ...draftDoc(),
      'tools': tools,
      'tools_budget': ?budget,
    };
    Map<String, Object?> manifestDoc(Map<String, Object?> draft) => {
      'schema': AgentManifest.schemaId,
      'version': 1,
      ...draft,
    };
    const quote = {'integration': 'tia', 'operation': 'getQuote'};
    const route = {'integration': 'tia', 'operation': 'getRoute'};
    const budget = {
      'max_spend_per_hire': 2500000,
      'max_spend_per_day': 50000000,
    };
    final listing = ToolPolicy(
      listed: {
        'tia': {'getQuote', 'getRoute'},
      },
      maxSpendPerHire: 10000000,
      maxSpendPerDay: 250000000,
    );
    AgentManifest deploy(Map<String, Object?> doc, {ToolPolicy? tools}) =>
        AgentManifestDraft.fromJson(
          doc,
        ).validate(policy, ManifestVersion.first, tools: tools);

    test('a reference keeps a kebab-case integration and an operationId', () {
      final t = ToolRef(integration: 'tia', operation: 'getRoute');
      expect(t, ToolRef(integration: 'tia', operation: 'getRoute'));
      expect(
        t.hashCode,
        ToolRef(integration: 'tia', operation: 'getRoute').hashCode,
      );
      expect(t, isNot(ToolRef(integration: 'tia', operation: 'getQuote')));
      expect(ToolRef(integration: 'a-b', operation: 'get_v2').toJson(), {
        'integration': 'a-b',
        'operation': 'get_v2',
      });
      for (final (integration, operation) in [
        ('TIA', 'getRoute'),
        ('tia', ''),
        ('tia', '2fa'),
        ('tia', 'get route'),
        ('tia', 'https://evil.example/pay'),
        ('t' * 33, 'getRoute'),
        ('tia', 'a' * 65),
      ]) {
        expect(
          () => ToolRef(integration: integration, operation: operation),
          problems([ManifestProblem.toolsMalformed]),
          reason: '$integration.$operation',
        );
      }
    });

    test('a budget needs two positive caps', () {
      final b = ToolsBudget(maxSpendPerHire: 1, maxSpendPerDay: 2);
      expect(b, ToolsBudget(maxSpendPerHire: 1, maxSpendPerDay: 2));
      expect(b.exceedsPrice(UsdcAmount.stroops(1)), isFalse);
      expect(b.exceedsPrice(UsdcAmount.stroops(0)), isTrue);
      for (final (hire, day) in [(0, 1), (1, 0), (-1, 5)]) {
        expect(
          () => ToolsBudget(maxSpendPerHire: hire, maxSpendPerDay: day),
          problems([ManifestProblem.toolsBudgetNotPositive]),
          reason: '($hire, $day)',
        );
      }
    });

    test('a draft without them writes neither key', () {
      final d = AgentManifestDraft.fromJson(draftDoc());
      expect(d.tools, isNull);
      expect(d.toolsBudget, isNull);
      expect(d.toJson(), draftDoc());
    });

    test('a draft parses them and writes them back', () {
      final doc = withTools([route, quote], budget);
      final d = AgentManifestDraft.fromJson(doc);
      expect(d.tools, [
        ToolRef(integration: 'tia', operation: 'getRoute'),
        ToolRef(integration: 'tia', operation: 'getQuote'),
      ]);
      expect(
        d.toolsBudget,
        ToolsBudget(maxSpendPerHire: 2500000, maxSpendPerDay: 50000000),
      );
      expect(d.toJson(), doc);
      expect(() => d.tools!.add(d.tools!.first), throwsUnsupportedError);
    });

    test('a published version keeps them', () {
      final m = AgentManifestDraft.fromJson(
        withTools([route], budget),
      ).validatePublished(policy, ManifestVersion.first);
      expect(m.tools, [ToolRef(integration: 'tia', operation: 'getRoute')]);
      expect(
        m.toolsBudget,
        ToolsBudget(maxSpendPerHire: 2500000, maxSpendPerDay: 50000000),
      );
    });

    test('the manifest keeps them through validate, toDraft and equality', () {
      final m = deploy(withTools([route], budget), tools: listing);
      expect(m.tools, [ToolRef(integration: 'tia', operation: 'getRoute')]);
      expect(m.toDraft().tools, m.tools);
      expect(m.toDraft().toolsBudget, m.toolsBudget);
      expect(
        AgentManifest.fromJson(
          manifestDoc(withTools([route], budget)),
          policy,
          tools: listing,
        ),
        m,
      );
      expect(m, isNot(deploy(draftDoc())));
      expect(m, isNot(deploy(withTools([quote], budget))));
      expect(m, isNot(deploy(withTools([route]))));
    });

    test('they are in the canonical form; a manifest without them is not '
        'changed', () {
      final plain = AgentManifest.fromJson(manifestDoc(draftDoc()), policy);
      final tooled = AgentManifest.fromJson(
        manifestDoc(withTools([route], budget)),
        policy,
      );
      expect(
        tooled.toCanonicalJson(),
        contains(
          '"tools":[{"integration":"tia","operation":"getRoute"}],'
          '"tools_budget":{"max_spend_per_day":50000000,'
          '"max_spend_per_hire":2500000}',
        ),
      );
      expect(plain.toCanonicalJson(), isNot(contains('tools')));
    });

    test('the budget is optional: the server applies its defaults', () {
      final m = deploy(withTools([route]), tools: listing);
      expect(m.toolsBudget, isNull);
    });

    test('malformed tools are reported in a draft', () {
      for (final bad in <Object?>[
        'tia',
        {'integration': 'tia'},
        [1],
        [
          {'integration': 'tia', 'operation': 3},
        ],
        [
          {'integration': 'Tia', 'operation': 'getRoute'},
        ],
        [
          {'integration': 'tia', 'operation': 'getRoute', 'url': 'x'},
        ],
      ]) {
        final expected =
            bad is List &&
                bad.first is Map &&
                (bad.first as Map).containsKey('url')
            ? [ManifestProblem.unknownKey]
            : [ManifestProblem.toolsMalformed];
        expect(
          () => AgentManifestDraft.fromJson(withTools(bad)),
          problems(expected),
          reason: '$bad',
        );
      }
    });

    test('a duplicate tool is refused, even in a draft', () {
      expect(
        () => AgentManifestDraft.fromJson(withTools([route, route])),
        problems([ManifestProblem.toolDuplicate]),
      );
    });

    test('an empty list is a draft in progress, refused on deploy', () {
      final d = AgentManifestDraft.fromJson(withTools(<Object?>[]));
      expect(d.problemsForDeploy(policy), [ManifestProblem.toolsEmpty]);
    });

    test('a malformed or non-positive budget is refused, even in a draft', () {
      for (final (bad, problem) in <(Object?, ManifestProblem)>[
        (5, ManifestProblem.toolsBudgetMalformed),
        ({'max_spend_per_hire': 1}, ManifestProblem.toolsBudgetMalformed),
        (
          {'max_spend_per_hire': '1', 'max_spend_per_day': 2},
          ManifestProblem.toolsBudgetMalformed,
        ),
        (
          {'max_spend_per_hire': 1.5, 'max_spend_per_day': 2},
          ManifestProblem.toolsBudgetMalformed,
        ),
        (
          {'max_spend_per_hire': 0, 'max_spend_per_day': 2},
          ManifestProblem.toolsBudgetNotPositive,
        ),
        (
          {'max_spend_per_hire': 1, 'max_spend_per_day': 2, 'x': 1},
          ManifestProblem.unknownKey,
        ),
      ]) {
        expect(
          () => AgentManifestDraft.fromJson(withTools([route], bad)),
          problems([problem]),
          reason: '$bad',
        );
      }
    });

    test('a budget without tools can be saved but not deployed', () {
      final doc = {...draftDoc(), 'tools_budget': budget};
      final d = AgentManifestDraft.fromJson(doc);
      expect(d.toolsBudget, isNotNull);
      expect(d.problemsForDeploy(policy), [
        ManifestProblem.toolsBudgetWithoutTools,
      ]);
    });

    test('with the server listing, an unlisted tool is refused', () {
      for (final tool in [
        {'integration': 'other', 'operation': 'getRoute'},
        {'integration': 'tia', 'operation': 'getAlert'},
      ]) {
        expect(
          () => deploy(withTools([route, tool]), tools: listing),
          problems([ManifestProblem.toolNotListed]),
          reason: '$tool',
        );
      }
      // Without a listing (a local check) only the shape is checked.
      expect(
        deploy(
          withTools([
            {'integration': 'other', 'operation': 'getRoute'},
          ]),
        ).tools,
        hasLength(1),
      );
    });

    test('with the server ceilings, a budget above them is refused', () {
      for (final over in [
        {'max_spend_per_hire': 10000001, 'max_spend_per_day': 50000000},
        {'max_spend_per_hire': 2500000, 'max_spend_per_day': 250000001},
      ]) {
        expect(
          () => deploy(withTools([route], over), tools: listing),
          problems([ManifestProblem.toolsBudgetAboveCeiling]),
          reason: '$over',
        );
      }
      final atCeiling = deploy(
        withTools(
          [route],
          {
            'max_spend_per_hire': 10000000,
            'max_spend_per_day': 250000000,
          },
        ),
        tools: listing,
      );
      expect(atCeiling.toolsBudget?.maxSpendPerDay, 250000000);
    });

    test('a per-hire cap above the price deploys; the Studio warns', () {
      final m = deploy(
        withTools(
          [route],
          {
            'max_spend_per_hire': 5000000,
            'max_spend_per_day': 50000000,
          },
        ),
        tools: listing,
      );
      expect(m.toolsBudget!.exceedsPrice(m.price), isTrue);
    });

    test('the policy rejects non-positive ceilings and cannot be changed', () {
      expect(
        () => ToolPolicy(listed: {}, maxSpendPerHire: 0, maxSpendPerDay: 1),
        throwsArgumentError,
      );
      expect(
        () => listing.listed['tia']!.add('getAlert'),
        throwsUnsupportedError,
      );
      expect(() => listing.listed['x'] = {}, throwsUnsupportedError);
    });
  });

  group('Reference examples', () {
    // Resolved from the package location, so the tests do not depend on the
    // directory `dart test` runs from.
    final packageRoot = File.fromUri(
      Isolate.resolvePackageUriSync(
        Uri.parse('package:puls3_domain/puls3_domain.dart'),
      )!,
    ).parent.parent.path;
    final dir = '$packageRoot/../docs/architecture/examples';
    Object? load(String file) =>
        jsonDecode(File('$dir/$file').readAsStringSync());
    const copyForge = 'agent-manifest.example.json';
    const workersAi = 'agent-manifest.workers-ai.example.json';
    const tools = 'agent-manifest.tools.example.json';
    final restrictive = ModelPolicy(workersAiModels: {}, paidProviders: {});

    test('S38 Copy Forge validates with anthropic enabled', () {
      final m = AgentManifest.fromJson(load(copyForge), policy);
      expect(m.version, ManifestVersion.first);
      expect(m.model.provider, 'anthropic');
      expect(policy.isPaid(m.model.provider), isTrue);
    });

    test('the tools example validates against a TIA listing', () {
      final listing = ToolPolicy(
        listed: {
          'tia': {'getQuote', 'getRoute', 'getAlert'},
        },
        maxSpendPerHire: 10000000,
        maxSpendPerDay: 250000000,
      );
      final m = AgentManifest.fromJson(load(tools), policy, tools: listing);
      expect(m.tools, hasLength(2));
      expect(m.toolsBudget?.maxSpendPerHire, 5000000);
      expect(
        () => AgentManifest.fromJson(
          load(tools),
          policy,
          tools: ToolPolicy(
            listed: {},
            maxSpendPerHire: 10000000,
            maxSpendPerDay: 250000000,
          ),
        ),
        problems([ManifestProblem.toolNotListed]),
      );
    });

    test('S39 the workers-ai example validates and is free', () {
      final m = AgentManifest.fromJson(load(workersAi), policy);
      expect(m.model, llama);
      expect(policy.isPaid(m.model.provider), isFalse);
    });

    test(
      'S40 each example fails with only a model problem when unsupported',
      () {
        expect(
          () => AgentManifest.fromJson(load(copyForge), restrictive),
          problems([ManifestProblem.modelProviderNotEnabled]),
        );
        expect(
          () => AgentManifest.fromJson(load(workersAi), restrictive),
          problems([ManifestProblem.modelNotAllowed]),
        );
      },
    );

    test('toJson gives back the source document, with no credential', () {
      for (final file in [copyForge, workersAi, tools]) {
        final doc = load(file);
        final json = AgentManifest.fromJson(doc, policy).toJson();
        expect(json, doc, reason: file);
        expect(canonicalJson(json), isNot(contains('credential')));
      }
    });
  });

  group('Shared invalid manifests (ADR-0016 D5)', () {
    // The TypeScript CLI copies these rules (puls3_cli_ts/src/manifest.ts) and
    // its tests read the same file, so the two copies cannot disagree on
    // whether a manifest is broken.
    final packageRoot = File.fromUri(
      Isolate.resolvePackageUriSync(
        Uri.parse('package:puls3_domain/puls3_domain.dart'),
      )!,
    ).parent.parent.path;
    final fixture =
        jsonDecode(
              File(
                '$packageRoot/../docs/architecture/examples/manifest-problems.json',
              ).readAsStringSync(),
            )
            as Map<String, Object?>;
    final rules = fixture['policy']! as Map<String, Object?>;
    final shared = ModelPolicy(
      workersAiModels: {
        ...(rules['workers_ai_models']! as List).cast<String>(),
      },
      paidProviders: {...(rules['paid_providers']! as List).cast<String>()},
    );

    // A deployed manifest is parsed and checked in one pass; a draft is
    // parsed, then validated for deploy (as `puls3 run` reads a file).
    AgentManifest read(Object? document) =>
        document is Map && document.containsKey('version')
        ? AgentManifest.fromJson(document, shared)
        : AgentManifestDraft.fromJson(
            document,
          ).validate(shared, ManifestVersion.first);

    final cases = (fixture['cases']! as List).cast<Map<String, Object?>>();
    test('has cases', () => expect(cases, hasLength(greaterThan(30))));
    for (final c in cases) {
      test(c['case'], () {
        expect(
          () => read(c['document']),
          problems([
            for (final name in (c['problems']! as List).cast<String>())
              ManifestProblem.values.byName(name),
          ]),
        );
      });
    }
  });
}

Map<String, Object?> draftDoc() => {
  'name': 'Copy Forge',
  'description': 'Rewrites marketing copy.',
  'skills': [
    {
      'id': 'rewrite',
      'name': 'Rewrite',
      'description': 'Rewrites copy.',
      'tags': ['copy'],
    },
  ],
  'model': {
    'provider': 'workers-ai',
    'id': '@cf/meta/llama-3.3-70b-instruct-fp8-fast',
  },
  'system_prompt': 'You rewrite copy in a clear voice.',
  'input': {'type': 'text', 'max_chars': 4000},
  'output': {'type': 'markdown', 'max_chars': 8000},
  'price': {'asset': 'USDC', 'amount': 3000000},
};
