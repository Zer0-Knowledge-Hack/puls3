# Contributing to puls3

This guide is for the team. It covers how to set up your machine, run the project, and get a pull request approved.

- [1. Set up your machine](#1-set-up-your-machine)
- [2. Run the project](#2-run-the-project)
- [3. How we work](#3-how-we-work)
- [4. Code conventions](#4-code-conventions)
- [5. Security rules](#5-security-rules)
- [6. Continuous integration](#6-continuous-integration)
- [7. Troubleshooting](#7-troubleshooting)

---

## 1. Set up your machine

Use **these exact versions**. CI uses them too, and mismatches cause dependency errors.

| Tool                    | Version                                  | Needed for                                                                 |
| ----------------------- | ---------------------------------------- | -------------------------------------------------------------------------- |
| Flutter (includes Dart) | **3.44.4** (Dart 3.12.2)                 | Everything                                                                 |
| Serverpod CLI           | **4.1.2**                                | Backend code generation                                                    |
| Melos                   | **8.10.1**                               | Unified workspace analyze/test commands                                    |
| Docker Desktop          | Latest                                   | Local Postgres + Redis for the backend                                     |
| Git                     | Latest                                   | Everything                                                                 |
| GitHub CLI (`gh`)       | Latest                                   | Optional, for PRs from the terminal                                        |
| Node.js                 | 22.13+                                   | Formatting, lint and the TypeScript packages                               |
| Rust + Stellar CLI      | Rust **1.98.1**+, Stellar CLI **30.1.0** | Only for Soroban contracts. See [contracts/README.md](contracts/README.md) |

### 1.1 Flutter and Dart

1. Follow the official guide for your OS: <https://docs.flutter.dev/get-started/install>. Choose the **web** target.
2. Switch to the pinned version:

   ```bash
   cd <your-flutter-folder>
   git fetch --tags
   git checkout 3.44.4
   flutter --version   # must say Flutter 3.44.4 and Dart 3.12.2
   ```

3. Check your setup: `flutter doctor`. For this project you only need **Chrome (web)** to be ✓.

### 1.2 Serverpod CLI

Upgrading or coming from an older version? See [Work with Serverpod 4](docs/operations/serverpod-4-migration.md).

```bash
dart pub global activate serverpod_cli 4.1.2
serverpod version
```

If `serverpod` is not found, add the pub cache `bin` folder to your `PATH`:

| OS            | Folder                         |
| ------------- | ------------------------------ |
| Windows       | `%LOCALAPPDATA%\Pub\Cache\bin` |
| macOS / Linux | `$HOME/.pub-cache/bin`         |

The CLI version must match the pinned Serverpod packages. A different major or
patch can produce a generated-code diff that CI rejects.

### 1.3 Melos

Melos 8 reads its configuration from the `melos:` section of the root
`pubspec.yaml`; there is no separate `melos.yaml`.

```bash
dart pub global activate melos 8.10.1
melos --version
```

If `melos` is not found, add `$HOME/.pub-cache/bin` (or
`%LOCALAPPDATA%\Pub\Cache\bin` on Windows) to your `PATH`.

On Windows, run `melos` from **Git Bash** (it ships with Git for Windows) or
WSL. Melos runs scripts with `cmd.exe` there, and the scripts are POSIX shell
(`case ... esac`, `if [ ... ]`), so they fail from cmd.exe or PowerShell.

### 1.4 Docker

Install Docker Desktop (<https://www.docker.com/products/docker-desktop>) and make sure it is running: `docker --version`.

---

## 2. Run the project

The canonical step-by-step path (fresh clone → server and app against testnet) is **[docs/infra/secrets.md → Run against testnet from a fresh clone](docs/infra/secrets.md#run-against-testnet-from-a-fresh-clone)**. This section only adds context.

### 2.1 Clone and install dependencies

```bash
git clone https://github.com/Zer0-Knowledge-Hack/puls3.git
cd puls3
flutter pub get        # installs the whole workspace (server, client, app)
# or: melos bs         # same pub workspace, plus Melos bootstrap/IDE files
```

The repo is a **Dart pub workspace**. The root `pubspec.yaml` groups `puls3_server`, `puls3_client`, and `puls3_flutter`, so one `pub get` covers all three.

### 2.2 Run the app (frontend only)

The app loads the agent catalog from the server and falls back to the bundled demo catalog when the server is unreachable, so it also runs without the backend:

```bash
cd puls3_flutter
flutter run -d chrome --dart-define-from-file=../.env
```

`../.env` is the root config (`cp .env.example .env`).

To check a production build:

```bash
flutter build web --release
npx http-server build/web -p 5000    # open http://localhost:5000
```

Use a port other than 8080, because the backend uses 8080.

### 2.3 Run the backend

Follow steps 2, 3 and 5 of the [canonical path](docs/infra/secrets.md#run-against-testnet-from-a-fresh-clone): local secrets, root `.env`, then `docker compose up --build --detach`, `set -a; . ../.env; set +a` and `dart bin/main.dart --apply-migrations` from `puls3_server/`. Stop with `Ctrl+C`, then `docker compose stop`.

| Service               | Local port  |
| --------------------- | ----------- |
| API server            | 8080        |
| Serverpod Insights    | 8081        |
| Web server            | 8082        |
| Postgres (dev / test) | 8090 / 9090 |
| Redis (dev / test)    | 8091 / 9091 |

### 2.4 After changing Serverpod models or endpoints

```bash
cd puls3_server
serverpod generate
```

Always commit the generated code. CI and reviewers check that `serverpod generate` leaves no diff.

### 2.5 Checks to run before opening a PR

Unified commands (Melos 8; on Windows, from Git Bash or WSL):

```bash
melos bs
melos run analyze
melos run test:unit
# With postgres_test and redis_test running:
melos run test:integration
# With the local sandbox from docs/testing/local-environment.md:
melos run test:e2e
```

CI runs the server E2E suites as the `e2e` job of `ci.yml` (defined in
`.github/workflows/e2e.yml`, #298). It is required (#371) and path-scoped: it runs
only when the server, domain, client, contracts or the sandbox setup scripts
change, and `gate` waits for it. The Flutter browser suite
(`.github/workflows/e2e-browser.yml`, #372) is non-gating until it is stable on
`main`.

The other jobs of `ci.yml` are also selected by the changed paths. A change in
`puls3_domain` runs the domain, server, E2E, Flutter app and Dart CLI checks,
because those packages depend on it. The tests of the workflow scripts
(`.github/scripts/*.test.js`) and of `scripts/tests/` run on every pull request.

To run the browser suite by hand, use `scripts/e2e-flutter-local.sh` (`--help` lists what
it needs).

The per-package detail:

```bash
# Domain
cd puls3_domain && dart analyze --fatal-infos && dart test

# Server (the unit set avoids services; test/integration needs them)
cd puls3_server && dart analyze --fatal-infos &&
  dart test $(ls -d test/*/ | grep -vE '/(integration|e2e|support|fixtures)/$')
serverpod generate && git diff --exit-code -- ../puls3_server ../puls3_client

# App
cd puls3_flutter && flutter analyze --fatal-infos && flutter test
flutter build web --release

# Contracts
cd contracts && cargo fmt --all -- --check
cargo clippy --all-targets -- -D warnings && cargo test
stellar contract build
```

### 2.6 Which tests does my change need

A change adds only the layers that apply to it. Write the layers in the issue's
**Tests** field and mirror them in the PR's **Tests** section; use `N/A` with
the reason for a layer that does not apply.

| What changed                                                         | Add                                                                                                                                              | Run with                                                                                                                                          |
| -------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------- |
| Server logic (endpoints, services, runtime)                          | Unit                                                                                                                                             | `melos run test:unit`                                                                                                                             |
| Persistence or a migration                                           | Integration                                                                                                                                      | `melos run test:integration` (needs `postgres_test` and `redis_test`)                                                                             |
| Behavior that crosses the server and the chain (hire, escrow, relay) | E2E                                                                                                                                              | `melos run test:e2e` (needs the local sandbox)                                                                                                    |
| Smart contract                                                       | Contract tests                                                                                                                                   | `cd contracts && cargo test`                                                                                                                      |
| Client, SDK or MCP                                                   | Unit, plus integration when the call shape matters (the SDK contract tests live in `puls3_server/test/integration/sdk_contract_test.dart`, #375) | `melos run test:unit`, then `melos run test:integration`                                                                                          |
| UI flow                                                              | Widget test, plus the browser suite when the hire flow changes                                                                                   | `melos run test:unit`; the browser suite is `puls3_flutter/integration_test/hire_flow_e2e_test.dart`, run in CI by `e2e-browser.yml` (non-gating) |
| Docs only                                                            | None (`N/A`)                                                                                                                                     | none                                                                                                                                              |

The commands are described in [2.5](#25-checks-to-run-before-opening-a-pr).

---

## 3. How we work

### 3.1 Issues

Every piece of work starts from an issue. Each issue has:

- **Exactly one area label:**
  - `area: docs` · `area: architecture` · `area: domain` · `area: contracts`
  - `area: backend` · `area: blueprints` · `area: frontend` · `area: infra`
- **One type label:** `type: feat` · `type: docs` · `type: spike` · `type: chore`
- **One priority:** `P0` (blocks a deadline) · `P1` · `P2`
- **A milestone:** `Stellar Odyssey (Sep 25)` · `Stellar Elite (Oct 10)` · `Serverpod (Oct 14)` · `HackMeridian (Oct 25)`

Each issue lists its **Deliverables**, **Acceptance criteria**, **How to verify**, **Out of scope**, and **Depends on**. Read all of them before starting. New issues use the **Task** form, which requires all of these fields.

**To take an issue:** assign yourself on GitHub and leave a comment. Check its **Depends on** list first: if a dependency is still open, coordinate with its owner.

Claim it **before** you start: `gh issue edit <N> --add-assignee @me`. As a safety net, when a pull request into `main` is opened (draft included), [`auto-assign.yml`](.github/workflows/auto-assign.yml) assigns its author to the pull request and to every open issue it closes or references with `Refs` that has no assignee. It never replaces an assignee: if the issue belongs to someone else, it comments on the pull request.

### 3.2 Branches

```
<type>/<issue-number>-<short-slug>
```

Examples: `feat/13-identity-registry`, `docs/2-vision`, `chore/29-ci`.

`<type>` is one of `feat`, `fix`, `docs`, `chore`, `ci`, `test`, `spike`. The rules are in [ADR-0015](docs/adr/0015-branching-and-artifact-versioning.md):

- **No issue:** only for work the Issue gate accepts without one (docs-only, or a PR labelled `no-issue`): `<type>/<short-slug>`.
- **Hotfix of a published SDK:** `hotfix/<package>-<issue-number>-<short-slug>`, branched from the release tag (`puls3_sdk-v0.1.0`) and cherry-picked back to `main`.
- **Spike sandbox an open issue asks for:** `sandbox/<short-slug>` (for example `sandbox/nirium` for #296). It is deleted when the issue closes.
- **Bot branches** (`dependabot/*`) keep the bot's naming.

Always branch from an up-to-date `main`. Review other people's PRs in a detached worktree (`git worktree add --detach <path> <sha>`); do not push `review-pr-*`, `pr-*` or `local/*` branches. GitHub deletes the branch of a merged PR; delete your branch yourself when you close a PR without merging. Tags are for releases only ([docs/sdk/releasing.md](docs/sdk/releasing.md), [docs/sdk/releasing-npm.md](docs/sdk/releasing-npm.md)).

### 3.3 Commits

We use [Conventional Commits](https://www.conventionalcommits.org):

```
feat(app): add hire confirmation screen
fix(server): reject replayed payment hashes
docs: add product vision
chore: pin Flutter version in CI
```

Keep commits small and focused. Keep tests and docs in the same commit as the code they cover.

The types are the branch types above, plus `build`, `refactor`, `perf` and `revert` when they apply.

### 3.4 Pull requests

1. Open the PR against `main`. The description is pre-filled from `.github/pull_request_template.md`.
2. In the description:
   - `Closes #N` **only if every acceptance criterion is met**. Otherwise, use `Refs #N` and say what is missing.
   - Copy the issue's acceptance criteria as a checklist and tick what is done.
   - Add evidence: command output, screenshots, GIFs, tx hashes, as the issue asks.
3. Add the same labels and milestone as the issue.
4. CI must be green.
5. The PR title is a Conventional Commit with the issue number: `feat(server): store the escrow on old hires (#307)`. Squash merge is the only merge method; it uses the title as the commit on `main`, and GitHub appends the PR number.
6. Merge through the merge queue: once the PR is approved and its checks are green, choose **Merge when ready** on the PR. From a terminal, `gh pr merge` does not work here: it tries to enable auto-merge, which this repository does not allow ("Auto merge is not allowed for this repository"), and it queues nothing. Use the API instead. `expectedHeadOid` makes the call fail if the branch moved since you looked, so it queues exactly the head you reviewed.

   Bash:

   ```bash
   gh api graphql -f query='mutation($id: ID!, $oid: GitObjectID!) { enqueuePullRequest(input: {pullRequestId: $id, expectedHeadOid: $oid}) { mergeQueueEntry { position state } } }' \
     -f id="$(gh pr view <N> --json id --jq .id)" -f oid="$(gh pr view <N> --json headRefOid --jq .headRefOid)"
   ```

   PowerShell:

   ```powershell
   $id = gh pr view <N> --json id --jq .id
   $oid = gh pr view <N> --json headRefOid --jq .headRefOid
   gh api graphql -f query='mutation($id: ID!, $oid: GitObjectID!) { enqueuePullRequest(input: {pullRequestId: $id, expectedHeadOid: $oid}) { mergeQueueEntry { position state } } }' -f id=$id -f oid=$oid
   ```

   The PR does not need to be up to date with `main`, so merging `main` into an approved branch is unnecessary, and it can cost the approval:
   - If the update changes the content, it needs a new approval.
   - If a reviewer pushes the update, their own approval no longer counts, whatever the update changes: someone other than the last pusher has to approve. The queue builds a temporary branch with the latest `main`, the PRs ahead in the queue and this PR. It runs `CI / gate`, `Secrets / scan` and `Issue gate / issue-gate` on that branch and squash-merges the PR when they pass. If a check fails there, or the PR no longer merges cleanly, the queue removes the PR, does not merge it, and says why on the PR. If the failure comes from the PR, fix the branch (that push needs a new approval) and add it to the queue again. If it is a known flaky check, add the PR to the queue again without changing it.

#### Stacked pull requests

Prefer independent PRs against `main`. When one PR has to build on another (`B -> A -> main`):

1. Keep at most **4 open PRs** in a stack.
2. Every PR except the last one uses `Refs #N`.
3. Merge in this order: merge `A` (when GitHub deletes `A`'s branch it retargets `B` to `main`; never delete `A`'s branch by hand while `A` is unmerged, because that closes `B`). Record `A`'s tip before its branch is deleted (`git rev-parse A`, or `A@{upstream}` while it exists), then run `git rebase --onto main <A's old tip> B` so only `B`'s own commits are replayed (a plain merge or rebase replays `A`'s squashed commits and usually conflicts). Push `B` with `git push --force-with-lease`, then ask for the final review on `B` after that push (the last push needs its own approval).

#### Closes vs Refs (enforced by `Issue gate / issue-gate`)

The `Issue gate` workflow reads the **Acceptance criteria** checkboxes of every issue the PR references:

- `Closes|Fixes|Resolves #N` (also the URL form, and issues linked by hand in the Development sidebar): the closing list comes from GitHub's own `closingIssuesReferences`, i.e. exactly what a merge would close. The check fails unless **every** acceptance criterion in issue #N is checked, and it lists the unchecked ones. Either tick them in the issue (with evidence), or change the keyword to `Refs #N` for partial work. Editing an issue does not trigger the check, so after ticking criteria **re-run the `Issue gate / issue-gate` job** (Actions tab, "Re-run jobs") or edit the PR description; until then it stays red.
- `Refs #N` (also `Part of #N` and `Related to #N`): the check passes and keeps one comment on the PR listing the criteria and deliverables still unchecked in #N, so the remaining work stays visible. When #N is open and has unchecked acceptance criteria, the PR description must list at least one matching criterion of #N in `## Acceptance criteria` — either still open (checked or unchecked in the PR) or already ticked in both the PR and the issue — keeping the criterion text unchanged (put evidence in `## Verification evidence` or a nested line; the template's empty `- [ ]` placeholder does not count), including on docs-only PRs, or the check fails and lists the open criteria to copy. It also fails when #N is open and every acceptance criterion is checked, because the merge would leave a finished issue open: change it to `Closes #N`, or untick a criterion that is not met. It also fails when the PR description ticks, with the same text, every criterion still unchecked in the open issue: tick them in the issue and use `Closes #N`, or untick in the description what is not met. Once the reviewer verifies the criteria claimed by a partial `Refs #N` PR, the **PR author** ticks those same verified boxes in the issue (before or right at merge), or a **maintainer** does it when the author lacks permission to edit the issue.
- No reference at all: the check fails if the PR changes anything other than docs. Maintainers can add the `no-issue` label to opt out; Dependabot PRs are skipped.

When every criterion gets checked after the work merged with `Refs` (for example, a criterion that can only be met after a merge), no pull request is left to close the issue. When an issue is edited or reopened, or when a same-repo pull request merges into `main`, the `Ready to close` workflow checks the affected open issue(s) and adds the `ready-to-close` label if every acceptance criterion is checked and a merged pull request of this repository references it. It removes the label when that stops being true. A manual run (`workflow_dispatch`) sweeps all open issues to reconcile missed or failed events. These issues are listed in the **Ready to close** view of the Puls3 project. The workflow never closes an issue: a maintainer checks the evidence and closes it. The logic and its tests live in `.github/scripts/ready-to-close.js`; run them with `node --test .github/scripts/ready-to-close.test.js`.

An issue with no **Acceptance criteria** checklist cannot be verified and does not block `Closes`. Checkboxes inside HTML comments are ignored. The gate files are listed in `.github/CODEOWNERS`, but that has no effect until code-owner reviews are required on `main` and a second code owner exists. The logic and its tests live in `.github/scripts/issue-gate.js`; run them with `node --test .github/scripts/issue-gate.test.js`.

**Review rule:** a PR with `Closes #N` is approved only when **every acceptance criterion is checked** and the issue's **How to verify** steps pass for the reviewer. A PR with `Refs #N` is approved when the criteria it claims are met and it says what is missing. It needs at least **1 approval from someone other than the author**. If something is missing, the reviewer requests changes and names the exact criterion that failed.

### 3.5 Where each area lives

This table follows [ADR-0001](docs/adr/0001-system-architecture.md#3-repo-layout).

| Area label           | Folder                                                                 |
| -------------------- | ---------------------------------------------------------------------- |
| `area: docs`         | `docs/`, `assets/`                                                     |
| `area: architecture` | `docs/adr/`, `docs/architecture/`, `docs/spikes/`, `spikes/`           |
| `area: blueprints`   | `docs/blueprints/`                                                     |
| `area: domain`       | `puls3_domain/` (pure Dart package, created by #9)                     |
| `area: contracts`    | `contracts/` (Cargo workspace, created by #12)                         |
| `area: backend`      | `puls3_server/`, and `puls3_client/` through `serverpod generate` only |
| `area: frontend`     | `puls3_flutter/`                                                       |
| `area: infra`        | `.github/`, `scripts/`                                                 |

### 3.6 Where docs live

[`docs/README.md`](docs/README.md) lists every folder of `docs/` and its audience. Add a row there when you add a folder.

| What you change                                                    | Where it goes                                                                         |
| ------------------------------------------------------------------ | ------------------------------------------------------------------------------------- |
| A page for users of the SDK, the CLI, the MCP server or the Studio | `docs/sdk/`, `docs/cli/`, `docs/mcp/` or `docs/studio/`. The docs site publishes them |
| The Spanish version of one of those pages                          | `docs-site/i18n/es/`, in the same pull request ([Language](#language))                |
| The docs site itself: theme, navigation, search, build             | `docs-site/`                                                                          |
| Decisions, architecture, runbooks and evidence                     | The matching folder of `docs/`                                                        |
| How to work on one package                                         | The `README.md` of that package                                                       |

When a pull request changes how the SDK, the CLI or the MCP server behaves, it changes their docs too.

---

## 4. Code conventions

### Architecture

- **Hexagonal:** business rules live in a pure Dart domain, which must not import Serverpod, Flutter, or the Stellar SDK. Frameworks and the chain are adapters behind ports. This is defined in ADR-0001 (#5).
- **`stellar_dart` stays in the ledger adapter:** it signs with private keys, so in `puls3_server/lib/` only files under `lib/src/ledger/` may import or export it. Everything else uses the adapter, for example `StellarSigningKey` (`stellar_key.dart`). `puls3_server/test/unit/architecture/stellar_dart_import_test.dart` checks every other `.dart` file in `puls3_server/lib/` and fails the `server` CI job (#533). Tests and `puls3_server/tool/` are not covered.
- **Flutter UI:**
  - **Atomic design:** `lib/src/ui/atoms`, `molecules`, `organisms`; screens in `lib/src/screens`.
  - **Container/presentational:** presentational widgets receive data through their constructors and never call the client. Only containers hold state and call services.
- **Money is never a `double`.** Store amounts as integers in the asset's smallest unit (USDC has 7 decimals, so 0.50 USDC = `5000000`).

### Design and brand

- Follow the **[brand guide](docs/brand/README.md)**.
- All colors, fonts, and spacing come from the theme file (`puls3_flutter/lib/src/theme/puls3_theme.dart`), which mirrors `docs/brand/tokens.json`. **No hex colors anywhere else.**
- Never use Stellar yellow `#FDDA24`, and never imitate the Stellar logo. Our identity is _inspired by_ Stellar, not copied.
- Use the logo SVGs from `assets/brand/`. Never retype the logo as text.

### Language

Code, comments, UI copy, docs, commits, and PRs are in **English**.

The one exception is the Spanish version of the published docs, in `docs-site/i18n/es/`. The English page in `docs/` changes first; the same pull request updates its Spanish counterpart or says why not. [`docs/glossary.md`](docs/glossary.md) fixes the product terms, and code samples stay identical in both languages.

### Formatting

Each file type has exactly one formatter. Indentation is set per language, not
per person.

| Files                           | Formatter     | Indentation | Command for that language                        |
| ------------------------------- | ------------- | ----------- | ------------------------------------------------ |
| `*.rs`                          | rustfmt       | 4 spaces    | `cargo fmt --all` in `contracts/`                |
| `*.dart`                        | `dart format` | 2 spaces    | `dart format <files>` (never the generated ones) |
| `*.ts`, `*.js`, `*.mjs`, `*.md` | Prettier      | 2 spaces    | `npx prettier --write <files>`                   |

JSON and YAML use 2 spaces (`.editorconfig`) and no formatter. Line endings are
LF on every system. `dart analyze`, Clippy, `tsc` and ESLint check correctness,
not layout.

One set of commands covers every language. Install them once with `npm ci` at
the root (Node 22.13+), and run `flutter pub get` so `dart format` reads each
package's settings.

```bash
npm run format          # fixes everything it can
npm run check           # changes nothing, lists what to format or fix
npm run hooks:install   # once: checks the staged files before every commit
```

- A missing toolchain (Rust, Flutter) is reported as skipped. CI runs all of them.
- The hook checks what you staged, never your unstaged changes, and your own
  hooks (also a global `core.hooksPath`) still run.
- A checkout made before the LF rule can keep CRLF files on Windows. With a
  clean work tree, run `git rm -rq --cached . && git reset -q --hard`.
- Hide the reformat commit from `git blame`:
  `git config blame.ignoreRevsFile .git-blame-ignore-revs`.

---

## 5. Security rules

The repo is **public**. Anything you push can be seen and copied.

- **Never commit secrets:** Stellar secret seeds (`S…`), API keys, passwords, or `.env` files.
- Local secrets live in git-ignored files (`puls3_server/.env`, `puls3_server/config/passwords.yaml`). Use `scripts/setup-local-secrets.sh` to create them.
- Read keys from environment variables, and document every new one in the root `.env.example` (and any new secret in [`docs/infra/secrets.md`](docs/infra/secrets.md)). `bash scripts/tests/env-inventory.test.sh` checks both.
- If you leak a secret, tell the team right away and rotate it. Deleting the commit is not enough.
- Security findings are listed in [`docs/audits/`](docs/audits/2026-10-25-smart-contract-audit.md). Cite them by date and ID (`audit 2026-10-25, R-1`) in issues, commits and tests.

---

## 6. Continuous integration

GitHub Actions runs only the checks affected by a change, except **Secrets**,
which scans every pull request, every merge queue run and every push to `main`.
In the merge queue, `CI / gate` detects the paths the queued changes touch, the
same way it does on a pull request.

| CI component | Paths                                                     | Commands                                                                       |
| ------------ | --------------------------------------------------------- | ------------------------------------------------------------------------------ |
| Domain       | `puls3_domain/` and workspace manifests                   | `dart analyze --fatal-infos`, `dart test`                                      |
| Server       | server, generated client, domain, and workspace manifests | `dart analyze --fatal-infos`, `dart test`, reproducible `serverpod generate`   |
| App          | Flutter app, generated client, and workspace manifests    | `flutter analyze --fatal-infos`, `flutter test`, `flutter build web --release` |
| Contracts    | `contracts/`                                              | format, Clippy, tests, and `stellar contract build`                            |
| Format       | all changes                                               | `npm test`, `npm run check -- --format --require-all`                          |
| Lint         | all changes                                               | `npm run check -- --lint`                                                      |
| Secrets      | all changes                                               | Gitleaks CLI 8.30.1 with the repository's Stellar seed rule                    |

The Dart/Flutter and Rust dependency caches are restored automatically. The
server job provides PostgreSQL and Redis service containers and creates an
ephemeral test-only `passwords.yaml`; no repository secret is required.

### Required `main` branch protection (repository admin)

An administrator must configure a ruleset for `main` with:

- pull requests required before merging;
- at least one approval from someone other than the author;
- required status checks: `CI / gate`, `Secrets / scan` and `Issue gate / issue-gate`;
- a required merge queue with squash as the merge method, instead of requiring
  branches to be up to date before merging (#463). The queue tests each PR on a
  temporary branch with the latest `main` and the PRs ahead of it, so two PRs
  that pass alone but break `main` together still cannot both merge, and nobody
  has to push to an approved branch only to catch up with `main`;
- stale approvals dismissed on new commits, and the most recent push approved by
  someone other than its author;
- direct pushes and force pushes blocked; and
- administrators included, unless an emergency bypass policy is documented.

The CI workflow always runs. It detects the changed paths, skips unrelated
component jobs, and exposes one stable `CI / gate` check. The gate fails if path
detection or any applicable component fails; skipped unrelated jobs are valid.

The acceptance tests that prove path filtering, merge blocking, secret
detection, and warm-cache duration require temporary remote pull requests and
repository-admin access. They cannot be proven by local commands alone.

---

## 7. Troubleshooting

| Problem                                                        | Fix                                                                                                                          |
| -------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| `version solving failed` / `requires SDK version ^3.12.2`      | Your Flutter is not 3.44.4 (Dart 3.12.2). See [1.1](#11-flutter-and-dart).                                                   |
| `serverpod: command not found`                                 | Add the pub cache `bin` folder to your `PATH` ([1.2](#12-serverpod-cli)).                                                    |
| `set it in puls3_server/.env` when running Docker              | Run `./scripts/setup-local-secrets.sh` first.                                                                                |
| Port 8080 already in use                                       | Another process uses it (maybe a static server). Stop it, or serve the web build on another port.                            |
| The web app shows an old version                               | Hard reload with `Ctrl+Shift+R`: Flutter caches the app in a service worker.                                                 |
| `AgentCatalogUnavailable`, or the catalog looks empty or stale | Read the server log line `[agent-catalog] warning: Agent catalog rebuild failed ...` and see [7.1](#71-soroban-rpc-timeout). |

### 7.1 Soroban RPC timeout

Every Soroban RPC call has a client timeout of 8 s, set with `PULS3_STELLAR_RPC_TIMEOUT_SECONDS` (a positive whole number of seconds; anything else stops the server at startup). It applies to each request, not to a whole catalog build, which on a cold start makes dozens of `simulateTransaction` calls. If one fails, the build is abandoned.

The cause is in the log line, which carries the exception type and message:

| Log message                                    | Meaning                                                                                               | Fix                                                                                                                                                                  |
| ---------------------------------------------- | ----------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `<method> timed out after <timeout>`           | The client timeout was hit.                                                                           | Raise the setting. 20 s is a good first try: above the documented 15 s simulation limit, below the 25 s request limit, and the value the Studio deploy already uses. |
| `<method> answered HTTP 504`                   | The server hit its request limit (`MAX_REQUEST_EXECUTION_DURATION`, 25 s by default).                 | Raising the client timeout will not help. Use another RPC provider.                                                                                                  |
| `<method> answered JSON-RPC error -32001: ...` | The server hit its simulation limit (`MAX_SIMULATE_TRANSACTION_EXECUTION_DURATION`, 15 s by default). | Same: use another RPC provider.                                                                                                                                      |

The 15 s and 25 s values are the `stellar-rpc` defaults from the [admin guide](https://developers.stellar.org/docs/data/apis/rpc/admin-guide/configuring). Providers can set their own, so the setting is not capped.

A larger value has a cost: while the chain is down, each request that triggers a rebuild waits until the call fails (up to the configured value) before it gets the stale catalog, so users wait longer during an outage.
