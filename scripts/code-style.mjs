// The code style commands of the repository (CONTRIBUTING.md, "Formatting").
//
//   format                  fixes everything it can
//   check [--format|--lint] changes nothing and lists what to format or fix
//         [--require-all]   fails when a toolchain is missing (CI)
//   staged                  checks the staged content of the staged files
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';

const PRETTIER_FILES = /\.(?:ts|tsx|js|jsx|mjs|cjs|md)$/;
const ESLINT_FILES = /^(?:puls3_[a-z]+_ts|docs-site|scripts)\/.*\.(?:ts|tsx|js|jsx|mjs|cjs)$|^[^/]+\.mjs$/;
// Written by `serverpod generate` and `flutter gen-l10n`.
const GENERATED_DART =
  /(?:^|\/)(?:lib\/src\/generated|lib\/src\/protocol|lib\/l10n\/generated)\/|(?:^|\/)serverpod_test_tools\.dart$/;
// Keeps each command line under the Windows limit.
const MAX_ARGUMENTS = 6000;

const dart = process.env.PULS3_DART ?? 'dart';
const cargo = process.env.PULS3_CARGO ?? 'cargo';
const rustfmt = process.env.PULS3_RUSTFMT ?? 'rustfmt';

const root = capture('git', ['rev-parse', '--show-toplevel']).stdout.toString().trim();
process.chdir(root);

const toFormat = new Set();
const toFix = new Set();
const skipped = new Set();
const failures = [];

function capture(command, args, options = {}) {
  // `dart` is a batch file on Windows, which only a shell can start.
  if (process.platform === 'win32' && command === dart) {
    // Quoting a bare batch name breaks its own path lookup, so quote only what needs it.
    const line = [command, ...args].map((part) => (/^[\w./\\:=-]+$/.test(part) ? part : `"${part}"`)).join(' ');
    return spawnSync(line, { shell: true, maxBuffer: 1 << 26, ...options });
  }
  return spawnSync(command, args, { maxBuffer: 1 << 26, ...options });
}

const text = (result) => `${result.stdout ?? ''}${result.stderr ?? ''}`.replace(/\r\n/g, '\n');
const relative = (file) => path.relative(root, path.resolve(root, file)).split(path.sep).join('/');

function listed(args) {
  const result = capture('git', args);
  if (result.status !== 0) throw new Error(text(result));
  return result.stdout.toString().split('\0').filter(Boolean);
}

function available(command, args, label) {
  if (capture(command, args).status === 0) return true;
  skipped.add(`${label} (${label === 'Rust' ? 'cargo' : 'dart'} not found)`);
  return false;
}

function chunks(files) {
  const groups = [];
  let length = MAX_ARGUMENTS;
  for (const file of files) {
    if (length + file.length > MAX_ARGUMENTS) {
      groups.push([]);
      length = 0;
    }
    groups.at(-1).push(file);
    length += file.length + 3;
  }
  return groups;
}

/** Warns when the local Dart is not the one of the Flutter SDK that CI formats with. */
function warnOtherDart() {
  const pinned = /^\s*sdk: '\^?([^']+)'/m.exec(
    fs.existsSync('pubspec.yaml') ? fs.readFileSync('pubspec.yaml', 'utf8') : '',
  );
  const local = /version: (\d+\.\d+)/.exec(text(capture(dart, ['--version'])));
  if (pinned && local && !pinned[1].startsWith(`${local[1]}.`)) {
    console.warn(`warning: CI formats with Dart ${pinned[1]}; your SDK is ${local[1]}.`);
  }
}

/** Without the resolved packages, `dart format` ignores the settings of each one. */
function dartResolved() {
  if (!fs.existsSync('pubspec.yaml') || fs.existsSync('.dart_tool/package_config.json')) return true;
  failures.push('Dart: run `flutter pub get` first, so `dart format` reads the package settings.');
  return false;
}

function runDart(files, write) {
  if (files.length === 0 || !available(dart, ['--version'], 'Dart')) return;
  if (!dartResolved()) return;
  warnOtherDart();
  const flags = write ? [] : ['--output=none', '--set-exit-if-changed'];
  for (const group of chunks(files)) {
    const result = capture(dart, ['format', ...flags, ...group]);
    const changed = [...text(result).matchAll(/^Changed (.+)$/gm)].map((match) => relative(match[1].trim()));
    if (!write) changed.forEach((file) => toFormat.add(file));
    if (result.status !== 0 && (write || changed.length === 0)) failures.push(`dart format:\n${text(result)}`);
  }
}

function runRust(files, write) {
  if (files.length === 0 || !available(cargo, ['fmt', '--version'], 'Rust')) return;
  const manifests = listed(['ls-files', '-co', '--exclude-standard', '-z', '*Cargo.toml']);
  const workspaces = manifests.filter(
    (manifest) =>
      !manifests.some((other) => other !== manifest && manifest.startsWith(`${path.posix.dirname(other)}/`)),
  );
  for (const manifest of workspaces) {
    const args = ['fmt', '--all', '--manifest-path', manifest];
    const result = capture(cargo, write ? args : [...args, '--', '--check', '-l']);
    const changed = result.stdout
      .toString()
      .split('\n')
      .map((line) => line.trim())
      .filter((line) => line.endsWith('.rs'))
      .map(relative);
    if (!write) changed.forEach((file) => toFormat.add(file));
    if (result.status !== 0 && (write || changed.length === 0)) failures.push(`cargo fmt:\n${text(result)}`);
  }
}

/** The Prettier options of `file`, or undefined when it is ignored. */
async function prettierOptions(prettier, file) {
  const info = await prettier.getFileInfo(file, { ignorePath: ['.gitignore', '.prettierignore'] });
  if (info.ignored || !info.inferredParser) return undefined;
  return { ...(await prettier.resolveConfig(file, { editorconfig: true })), filepath: file };
}

async function runPrettier(files, write) {
  if (files.length === 0) return;
  const prettier = await import('prettier');
  for (const file of files) {
    try {
      const options = await prettierOptions(prettier, file);
      if (!options) continue;
      const source = fs.readFileSync(file, 'utf8');
      if (await prettier.check(source, options)) continue;
      if (write) fs.writeFileSync(file, await prettier.format(source, options));
      else toFormat.add(file);
    } catch (error) {
      failures.push(`prettier ${file}: ${error.message}`);
    }
  }
}

function report(results) {
  for (const result of results) {
    if (result.errorCount === 0) continue;
    const file = relative(result.filePath);
    toFix.add(file);
    for (const message of result.messages.filter((entry) => entry.severity === 2)) {
      console.error(`${file}:${message.line}:${message.column} ${message.message} (${message.ruleId ?? 'parse'})`);
    }
  }
}

async function runEslint(files, write) {
  if (files.length === 0) return;
  const { ESLint } = await import('eslint');
  const eslint = new ESLint({ cwd: root, fix: write, warnIgnored: false });
  const results = await eslint.lintFiles(files);
  if (write) await ESLint.outputFixes(results);
  else report(results);
}

function worktreeFiles() {
  const files = listed(['ls-files', '-co', '--exclude-standard', '-z']).filter((file) => fs.existsSync(file));
  return {
    dart: files.filter((file) => file.endsWith('.dart') && !GENERATED_DART.test(file)),
    rust: files.filter((file) => file.endsWith('.rs')),
    prettier: files.filter((file) => PRETTIER_FILES.test(file)),
    eslint: files.filter((file) => ESLINT_FILES.test(file)),
  };
}

/** Checks what the commit would hold: the index, never the working tree. */
async function staged() {
  const files = listed(['diff', '--cached', '--name-only', '--diff-filter=ACMR', '-z']);
  const blob = (file) => capture('git', ['show', `:${file}`]).stdout;
  const piped = (command, args, file, label, cwd) => {
    const input = blob(file);
    const result = capture(command, args, { input, cwd });
    if (result.status !== 0) failures.push(`${label} ${file}:\n${text(result)}`);
    else if (result.stdout.toString().replace(/\r\n/g, '\n') !== input.toString().replace(/\r\n/g, '\n')) {
      toFormat.add(file);
    }
  };

  const dartFiles = files.filter((file) => file.endsWith('.dart') && !GENERATED_DART.test(file));
  if (dartFiles.length > 0 && available(dart, ['--version'], 'Dart') && dartResolved()) {
    for (const file of dartFiles) piped(dart, ['format', '-o', 'show', '--stdin-name', file], file, 'dart format');
  }
  const rustFiles = files.filter((file) => file.endsWith('.rs'));
  if (rustFiles.length > 0 && available(rustfmt, ['--version'], 'Rust')) {
    for (const file of rustFiles) {
      const args = ['--edition', rustEdition(file), '--emit', 'stdout', '--quiet'];
      // rustfmt looks for its settings from here; the folder may be gone from the work tree.
      let cwd = path.resolve(path.dirname(file));
      while (!fs.existsSync(cwd)) cwd = path.dirname(cwd);
      piped(rustfmt, args, file, 'rustfmt', cwd);
    }
  }

  const prettierFiles = files.filter((file) => PRETTIER_FILES.test(file));
  if (prettierFiles.length > 0) {
    const prettier = await import('prettier');
    for (const file of prettierFiles) {
      try {
        const options = await prettierOptions(prettier, file);
        if (options && !(await prettier.check(blob(file).toString(), options))) toFormat.add(file);
      } catch (error) {
        failures.push(`prettier ${file}: ${error.message}`);
      }
    }
  }

  const eslintFiles = files.filter((file) => ESLINT_FILES.test(file));
  if (eslintFiles.length > 0) {
    const { ESLint } = await import('eslint');
    const eslint = new ESLint({ cwd: root });
    for (const file of eslintFiles) {
      report(await eslint.lintText(blob(file).toString(), { filePath: path.resolve(file), warnIgnored: false }));
    }
  }
}

/** The edition of the nearest manifest that states one. */
function rustEdition(file) {
  for (let dir = path.dirname(file); ; dir = path.dirname(dir)) {
    const manifest = path.join(dir, 'Cargo.toml');
    if (fs.existsSync(manifest)) {
      const edition = /^edition\s*=\s*"(\d{4})"/m.exec(fs.readFileSync(manifest, 'utf8'))?.[1];
      if (edition) return edition;
    }
    if (dir === '.') return '2021';
  }
}

function summary(requireAll) {
  if (toFormat.size > 0)
    console.log(
      `Files to format:\n${[...toFormat]
        .sort()
        .map((f) => `  ${f}`)
        .join('\n')}`,
    );
  if (toFix.size > 0)
    console.log(
      `Files to fix:\n${[...toFix]
        .sort()
        .map((f) => `  ${f}`)
        .join('\n')}`,
    );
  for (const failure of failures) console.error(failure.trimEnd());
  for (const name of skipped) console.log(`Skipped: ${name}`);
  const failed = toFormat.size + toFix.size + failures.length > 0 || (requireAll && skipped.size > 0);
  if (!failed) console.log(skipped.size > 0 ? 'Everything that ran passed.' : 'All checks passed.');
  return failed ? 1 : 0;
}

const [command, ...flags] = process.argv.slice(2);
if (command === 'staged') {
  await staged();
  const status = summary(false);
  if (status !== 0) console.log('Run `npm run format`, then stage the result.');
  process.exitCode = status;
} else if (command === 'format' || command === 'check') {
  const write = command === 'format';
  const files = worktreeFiles();
  const only = flags.includes('--format') ? 'format' : flags.includes('--lint') ? 'lint' : undefined;
  // ESLint fixes run first, so Prettier has the last word on the layout.
  if (only !== 'format') await runEslint(files.eslint, write);
  if (only !== 'lint') {
    runRust(files.rust, write);
    runDart(files.dart, write);
    await runPrettier(files.prettier, write);
  }
  process.exitCode = summary(flags.includes('--require-all'));
} else {
  console.error('Usage: node scripts/code-style.mjs format | check [--format|--lint] [--require-all] | staged');
  process.exitCode = 2;
}
