# Shared code style (#515)

Branch `chore/515-code-style`, stacked on `ci/492-docs-site-checks` (#512). Delivery: `ask-on-risk`. Tests: `node --test scripts/tests/code-style.test.mjs`.

## Specs

Quoted verbatim from issue #515.

- S1: `.editorconfig` at the root (UTF-8, LF, final newline, indentation per file type) that agrees with rustfmt and `dart format`.
- S2: `.gitattributes` with `* text=auto eol=lf`.
- S3: A Prettier configuration at the root with an exact pinned version and a `.prettierignore` (generated code, lockfiles, build outputs, Dart and Rust trees). Proposed, to confirm in review: `singleQuote`, `printWidth: 120`, `proseWrap: preserve`.
- S4: CI checks: `dart format --output=none --set-exit-if-changed` with the pinned Flutter SDK (3.44.4), and `prettier --check`. Generated Dart files are excluded.
- S5: One commit that only reformats, listed in `.git-blame-ignore-revs`.
- S6: A "Formatting" subsection in `CONTRIBUTING.md` section 4 with the table above and the command per language.
- S7: ESLint with a flat configuration at the root (`typescript-eslint`, `eslint-config-prettier`), pinned versions, for the `puls3_*_ts` packages and `docs-site`.
- S8: `.vscode/settings.json` and `.vscode/extensions.json`: format on save with the formatter of each language.
- S9: `AGENTS.md` at the root: the style standard, and "format and lint the changed files before committing".
- S10: A versioned pre-commit hook that formats or checks only the staged files, with a one-line setup step in `CONTRIBUTING.md`. It must not disable hooks the contributor already has (for example a global `core.hooksPath`).
- S11: Markdown safety: `embeddedLanguageFormatting: off`, and a comparison of the rendered HTML of every Markdown file before and after the reformat commit, with a local GitHub Flavored Markdown renderer.
- S12: A root `package.json` that pins Prettier and ESLint and gives two commands that cover every language, run by one Node script so they work on Windows, macOS and Linux:
  - `npm run format`: fixes everything it can (`cargo fmt`, `dart format`, `prettier --write`, `eslint --fix`).
  - `npm run check`: changes nothing, runs every format and lint check even after one fails, and ends with the list of files to format or fix and a non-zero exit code.

Acceptance criteria:

- A1: Each file type has one formatter, documented in `CONTRIBUTING.md`.
- A2: Running every formatter on a clean checkout changes no file, on Windows and Linux.
- A3: CI fails on an unformatted Dart, Rust, TypeScript or Markdown file, and on an ESLint error.
- A4: `npm run format` followed by `npm run check` passes, unless a lint error needs a manual fix, which `check` names with its file.
- A5: `npm run check` reports a missing toolchain (Rust, Flutter) as skipped, by name, and never as passed.
- A6: The CI jobs and the pre-commit hook use the same configuration and pinned versions as these commands.
- A7: The format and lint jobs are required by `gate`, so a failing one blocks the merge.
- A8: With the hook set up, an unformatted staged file cannot be committed as it is, and unstaged changes are not added to the commit.
- A9: Markdown preview does not change: tables, formulas, text with `_` or `*`, code blocks, nested lists and `> [!NOTE]` alerts render the same as before. A file that cannot keep its rendering is listed in `.prettierignore`.
- A10: Generated code is not reformatted, and `serverpod generate` leaves no formatting diff that fails CI.
- A11: The reformat commit contains no behavior change.
- A12: `puls3_cli_ts` tests pass, including `reference_doc.test.ts`.
- A13: The docs site translation checks and build pass.

## Tasks

- T1 (S1, S2, S3, S7, S8, S12): configuration, root package, `scripts/code-style.mjs` with tests. inline. done, 11f7861c
- T2 (S10): pre-commit hook and installer that keeps existing hooks. inline. done, 11f7861c
- T3 (S5, S11): reformat-only commit and rendered-HTML comparison; `.git-blame-ignore-revs`. inline. done, b62dc1e3
- T4 (S4, S6, S9): CI jobs in `gate`, `CONTRIBUTING.md`, `AGENTS.md`. inline. done, commit of this update
- T5: cross-provider verification with agy. delegated verifier. done, PASS

## Log

- L1 (2026-12-11, user): "Implementa el 515 y has que te revise agy"
- L2: #509-#512 are still open, so the branch is stacked on #512 instead of `main`.
- L3: assumption: `design/` is outside Prettier and ESLint, because #514 removes `design/logo-lab`.
- L4: RED 6/6 before the script existed; GREEN 7/7. Windows `dart` was reported missing (quoted batch name); fixed with a test.
- L5: rendered GFM HTML of 248 Markdown files is identical; `.github/pull_request_template.md` is ignored because Prettier changed it.
- L6: Markdown outside the generated folders stays under Prettier inside the Dart and Rust trees too, so CI still fails on it.
- L7: the reformat broke `blueprints.test.sh` (table padding); the test now accepts it.
- L8: already failing on the base: `env-inventory.test.sh` (`PULS3_DOCS_URL` missing from `.env.example`).
- L9: not run locally: Linux, `serverpod generate` (CLI not installed), server integration and e2e tests.
- L10: a squash merge changes the hash in `.git-blame-ignore-revs`; deliver the reformat commit on its own pull request and record the merged hash.
  Risk: item 5 (CI jobs, new development dependencies).
- L11 (2026-12-21, user): "Implementa lo que falta y has que cierre esa issue."
- L12: #516 was squashed as a7875303; `.git-blame-ignore-revs` still listed b62dc1e3, which is not in main. Now lists a7875303.
- L13: A2 on Linux and A3 are checked by the `format` and `lint` jobs of CI on main (a7875303: success, and `gate` requires them).
