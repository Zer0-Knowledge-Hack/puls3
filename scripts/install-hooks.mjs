// Installs the pre-commit hook of this repository without disabling the hooks
// the contributor already has. git reads one hooks directory only, so this one
// holds a wrapper for every client hook: it runs the previous hook first, and
// pre-commit then runs .githooks/pre-commit of the checked-out branch.
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';

const HOOKS = [
  'applypatch-msg',
  'pre-applypatch',
  'post-applypatch',
  'pre-commit',
  'pre-merge-commit',
  'prepare-commit-msg',
  'commit-msg',
  'post-commit',
  'pre-rebase',
  'post-checkout',
  'post-merge',
  'pre-push',
  'post-rewrite',
  'pre-auto-gc',
  'sendemail-validate',
];

function git(...args) {
  try {
    return execFileSync('git', args, { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim();
  } catch {
    return '';
  }
}

// Outside .git/hooks and outside the work tree, so every branch and worktree has it.
const common = path.resolve(git('rev-parse', '--git-common-dir'));
const target = path.join(common, 'puls3-hooks');
const posix = (value) => value.split(path.sep).join('/');
const quote = (value) => `'${value.replace(/'/g, `'\\''`)}'`;

const marker = path.join(target, 'previous');
const local = git('config', '--local', '--type=path', '--get', 'core.hooksPath');
// A second run keeps what the first one found.
let previous = fs.existsSync(marker) ? fs.readFileSync(marker, 'utf8').trim() : '';
if (local && path.resolve(local) !== target) previous = local;

// Without a local setting, the global or system one is read on each run.
const lookup = previous
  ? `previous=${quote(posix(previous))}`
  : [
      'previous=$(git config --global --type=path --get core.hooksPath ||',
      '  git config --system --type=path --get core.hooksPath ||',
      '  echo "$(git rev-parse --git-common-dir)/hooks")',
    ].join('\n');

fs.mkdirSync(target, { recursive: true });
fs.writeFileSync(marker, `${previous}\n`);
for (const hook of HOOKS) {
  const lines = ['#!/bin/sh', '# Written by `npm run hooks:install`.', lookup, `hook="$previous/${hook}"`];
  if (hook === 'pre-commit') {
    lines.push(
      'if [ -x "$hook" ]; then "$hook" "$@" || exit $?; fi',
      'ours="$(git rev-parse --show-toplevel)/.githooks/pre-commit"',
      'if [ -f "$ours" ]; then exec sh "$ours" "$@"; fi',
    );
  } else {
    lines.push('if [ -x "$hook" ]; then exec "$hook" "$@"; fi');
  }
  fs.writeFileSync(path.join(target, hook), `${lines.join('\n')}\n`, { mode: 0o755 });
}
execFileSync('git', ['config', '--local', 'core.hooksPath', posix(target)]);
console.log(`Hooks installed in ${posix(target)}. Your previous hooks still run.`);
