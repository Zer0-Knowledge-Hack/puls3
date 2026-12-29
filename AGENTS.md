# Agent instructions

Read [CONTRIBUTING.md](CONTRIBUTING.md) first. `contracts/` also has its own
[AGENTS.md](contracts/AGENTS.md).

## Pull requests

- When opening or updating a PR that references an issue, copy its
  `## Acceptance criteria` checklist into the PR description keeping the
  criterion text unchanged (put evidence in `## Verification evidence` or a
  nested line), tick only verified criteria, and (once verified) tick the same
  criteria in the issue (a maintainer does it if the author lacks permission).
  `Refs #N` (and `Part of` / `Related to`) fails the issue gate unless the
  checklist lists at least one open criterion of `#N` or one ticked in both the
  PR and `#N`.

## Code style

- One formatter per language: rustfmt for Rust, `dart format` for Dart, Prettier
  for TypeScript, JavaScript and Markdown. Do not format by hand and do not add
  another formatter.
- Indentation: 4 spaces for Rust; 2 for Dart, TypeScript, JavaScript, JSON, YAML
  and Markdown. UTF-8, LF, final newline (`.editorconfig`).
- Do not format generated code (`puls3_client/lib/src/protocol/`,
  `puls3_server/lib/src/generated/`).

## Before committing

Format and lint the changed files:

```bash
npm run format
npm run check
```

Do not skip the pre-commit hook (`--no-verify`).
