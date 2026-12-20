// Runs scripts/code-style.mjs and the hook installer against throwaway
// repositories, through their command line.
import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const script = path.join(root, 'scripts/code-style.mjs');

const formatted = "export const a = 'x';\n";
const unformatted = 'export const a   =   "x"\n';

function repo(t, files = {}) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'puls3-style-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  git(dir, 'init', '-q');
  git(dir, 'config', 'user.name', 'test');
  git(dir, 'config', 'user.email', 'test@example.com');
  git(dir, 'config', 'core.autocrlf', 'false');
  git(dir, 'config', 'core.hooksPath', path.join(dir, '.git/hooks'));
  write(dir, {
    '.prettierrc.json': '{"singleQuote":true}\n',
    'eslint.config.mjs': "export default [{ rules: { 'no-unused-vars': 'error' } }];\n",
    ...files,
  });
  return dir;
}

function write(dir, files) {
  for (const [name, text] of Object.entries(files)) {
    fs.mkdirSync(path.dirname(path.join(dir, name)), { recursive: true });
    fs.writeFileSync(path.join(dir, name), text);
  }
}

const git = (cwd, ...args) => execFileSync('git', args, { cwd, encoding: 'utf8' });
const read = (dir, name) => fs.readFileSync(path.join(dir, name), 'utf8');

function run(cwd, args, env = {}) {
  const result = spawnSync(process.execPath, [script, ...args], {
    cwd,
    encoding: 'utf8',
    env: { ...process.env, ...env },
  });
  return { status: result.status, output: result.stdout + result.stderr };
}

test('check names every file to format or fix, changes nothing and fails', (t) => {
  const lint = 'const unused = 1;\n';
  const dir = repo(t, { 'puls3_x_ts/a.mjs': unformatted, 'puls3_x_ts/b.mjs': lint });
  const { status, output } = run(dir, ['check']);
  assert.equal(status, 1, output);
  assert.match(output, /Files to format:\n {2}puls3_x_ts\/a\.mjs/);
  assert.match(output, /Files to fix:\n {2}puls3_x_ts\/b\.mjs/);
  assert.equal(read(dir, 'puls3_x_ts/a.mjs'), unformatted);
});

test('format followed by check passes', (t) => {
  const dir = repo(t, { 'puls3_x_ts/a.mjs': unformatted });
  assert.equal(run(dir, ['format']).status, 0);
  assert.equal(read(dir, 'puls3_x_ts/a.mjs'), formatted);
  const { status, output } = run(dir, ['check']);
  assert.equal(status, 0, output);
});

test('a missing toolchain is reported as skipped, by name, and fails with --require-all', (t) => {
  const dir = repo(t, { 'lib/a.dart': 'void main() {}\n', 'contracts/Cargo.toml': '', 'contracts/src/a.rs': '' });
  const env = { PULS3_DART: 'no-such-dart', PULS3_CARGO: 'no-such-cargo' };
  const { status, output } = run(dir, ['check', '--format'], env);
  assert.equal(status, 0, output);
  assert.match(output, /Skipped: Dart \(dart not found\)/);
  assert.match(output, /Skipped: Rust \(cargo not found\)/);
  assert.doesNotMatch(output, /All checks passed/);
  assert.equal(run(dir, ['check', '--format', '--require-all'], env).status, 1);
});

test('generated code is not formatted', (t) => {
  const dir = repo(t, { 'docs-site/build/a.js': unformatted, '.prettierignore': 'build/\n' });
  const { status, output } = run(dir, ['check', '--format']);
  assert.equal(status, 0, output);
});

test('staged checks the index, not the working tree', (t) => {
  const dir = repo(t, { 'a.mjs': unformatted });
  git(dir, 'add', 'a.mjs');
  fs.writeFileSync(path.join(dir, 'a.mjs'), formatted);
  const bad = run(dir, ['staged']);
  assert.equal(bad.status, 1, bad.output);
  assert.match(bad.output, /a\.mjs/);

  git(dir, 'add', 'a.mjs');
  fs.writeFileSync(path.join(dir, 'a.mjs'), unformatted);
  const good = run(dir, ['staged']);
  assert.equal(good.status, 0, good.output);
});

test('the installed hook blocks the commit and still runs the hooks the contributor had', (t) => {
  const dir = repo(t, { 'a.mjs': unformatted });
  write(dir, {
    '.git/hooks/pre-commit': '#!/bin/sh\necho "own pre-commit"\n',
    '.git/hooks/commit-msg': '#!/bin/sh\necho "own commit-msg"\n',
    '.githooks/pre-commit': `#!/bin/sh\nexec node "${script.replace(/\\/g, '/')}" staged\n`,
  });
  for (const hook of ['pre-commit', 'commit-msg']) fs.chmodSync(path.join(dir, '.git/hooks', hook), 0o755);
  const installed = spawnSync(process.execPath, [path.join(root, 'scripts/install-hooks.mjs')], {
    cwd: dir,
    encoding: 'utf8',
  });
  assert.equal(installed.status, 0, installed.stderr);

  git(dir, 'add', 'a.mjs');
  const commit = () => spawnSync('git', ['commit', '-qm', 'x'], { cwd: dir, encoding: 'utf8' });
  const blocked = commit();
  assert.notEqual(blocked.status, 0);
  assert.match(blocked.stdout + blocked.stderr, /own pre-commit/);

  fs.writeFileSync(path.join(dir, 'a.mjs'), formatted);
  git(dir, 'add', 'a.mjs');
  const accepted = commit();
  assert.equal(accepted.status, 0, accepted.stderr);
  assert.match(accepted.stdout + accepted.stderr, /own commit-msg/);
});

const noDart = spawnSync('dart --version', { shell: true }).status !== 0 && 'dart is not installed';

test('check names an unformatted Dart file, in the worktree and in the index', { skip: noDart }, (t) => {
  const dir = repo(t, { 'lib/a.dart': 'void main( ){ }\n' });
  const checked = run(dir, ['check', '--format']);
  assert.equal(checked.status, 1, checked.output);
  assert.match(checked.output, /Files to format:\n {2}lib\/a\.dart/);

  git(dir, 'add', 'lib/a.dart');
  const staged = run(dir, ['staged']);
  assert.equal(staged.status, 1, staged.output);
  assert.match(staged.output, /Files to format:\n {2}lib\/a\.dart/);
});

test('staged asks for `pub get`, as check does, before it formats Dart', { skip: noDart }, (t) => {
  const dir = repo(t, { 'pubspec.yaml': 'name: x\n', 'lib/a.dart': 'void main() {}\n' });
  git(dir, 'add', 'lib/a.dart');
  const { status, output } = run(dir, ['staged']);
  assert.equal(status, 1, output);
  assert.match(output, /flutter pub get/);
});

const noRustfmt = spawnSync('rustfmt', ['--version']).status !== 0 && 'rustfmt is not installed';

test('staged checks a Rust file whose folder left the work tree', { skip: noRustfmt }, (t) => {
  const dir = repo(t, { 'src/a.rs': 'fn  main( ){}\n' });
  git(dir, 'add', 'src/a.rs');
  fs.rmSync(path.join(dir, 'src'), { recursive: true });
  const { status, output } = run(dir, ['staged']);
  assert.equal(status, 1, output);
  assert.match(output, /Files to format:\n {2}src\/a\.rs/);
});
