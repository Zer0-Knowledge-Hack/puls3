# Agent instructions

Read [CONTRIBUTING.md](CONTRIBUTING.md) first. `contracts/` also has its own
[AGENTS.md](contracts/AGENTS.md).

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
