/** docs/cli/reference.md (#225, #444), read from the repository. */
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { describe, test } from 'node:test';

import {
  apiUrlVariable,
  ExitCodes,
  refreshTokenVariable,
  runPuls3,
  secretKeyVariable,
  sessionFileVariable,
  walletVariable,
} from '../src/cli.js';

const reference = readFileSync('../docs/cli/reference.md', 'utf8');

/** `group action`, or `group` alone when the second word is an option (`run --manifest`). */
function command(words: string): string {
  const [group, action] = words.split(' ');
  return action !== undefined && !action.startsWith('-') ? `${group} ${action}` : group!;
}

async function commandsInUsage(): Promise<string[]> {
  let out = '';
  await runPuls3(['--help'], {
    connect: () => {
      throw new Error('no connection for --help');
    },
    environment: {},
    out: (text) => {
      out += text;
    },
    err: () => {},
  });
  const commands: string[] = [];
  let inList = false;
  for (const line of out.split('\n')) {
    if (line.startsWith('Commands:')) {
      inList = true;
      continue;
    }
    if (inList && line.trim() === '') break;
    const match = /^ {2}([a-z]+(?: [a-z-]+)?)\b/.exec(line);
    if (inList && match !== null) commands.push(command(match[1]!));
  }
  return commands;
}

function commandsInReference(): string[] {
  const commands: string[] = [];
  for (const line of reference.split('\n')) {
    if (!line.startsWith('### `')) continue;
    // A heading can name two commands: `hire prepare-complete <id>` and `hire prepare-reject <id> ...`.
    for (const m of line.matchAll(/`([a-z]+(?: [a-z-]+)?)[^`]*`/g)) commands.push(command(m[1]!));
  }
  return commands;
}

describe('docs/cli/reference.md', () => {
  test('documents every command of the binary, and no other', async () => {
    const usage = await commandsInUsage();
    assert.ok(usage.length > 0);
    assert.deepEqual(new Set(commandsInReference()), new Set(usage));
  });

  test('documents every exit code', () => {
    for (const code of Object.values(ExitCodes)) {
      // A table cell of the code, alone or in a list: Prettier pads the cells.
      assert.match(reference, new RegExp(`\\| *${code} *[|,]|, ${code} *\\|`), `exit ${code}`);
    }
  });

  test('documents every environment variable the CLI reads', () => {
    for (const name of [
      apiUrlVariable,
      walletVariable,
      refreshTokenVariable,
      sessionFileVariable,
      secretKeyVariable,
      'CLOUDFLARE_ACCOUNT_ID',
      'CLOUDFLARE_API_TOKEN',
      'ANTHROPIC_API_KEY',
    ]) {
      assert.ok(reference.includes(`\`${name}\``), name);
    }
  });

  test('holds no secret, seed or token', () => {
    // A Stellar secret seed, a puls3 refresh token, an Anthropic key.
    assert.doesNotMatch(reference, /\bS[A-Z2-7]{55}\b/);
    // The prefix alone may name what a session looks like (`sajrt:…`), but no
    // real refresh token, which goes on with its encoded parts.
    assert.doesNotMatch(reference, /sajrt:[A-Za-z0-9+/=]{4,}/);
    assert.doesNotMatch(reference, /sk-ant-[A-Za-z0-9_-]{10,}/);
  });

  test('says what the CLI signs and points at the app', () => {
    assert.ok(reference.includes('**It signs transactions only in `studio deploy`**'));
    assert.ok(reference.includes('Every other command never submits a transaction.'));
    // The session and the key are told apart, because they were mixed up (#468).
    assert.ok(reference.includes('## Session and key: two different things'));
    assert.ok(reference.includes('puls3.org'));
  });
});

/** The reference section of [name]: its `### ` heading line and everything up to the next heading. */
function sectionOf(name: string): string {
  const lines = reference.split('\n');
  const start = lines.findIndex((l) => l.startsWith('### `') && l.includes(`\`${name}`));
  if (start < 0) return '';
  const next = lines.findIndex((l, i) => i > start && (l.startsWith('### ') || l.startsWith('## ')));
  return lines.slice(start, next < 0 ? undefined : next).join('\n');
}

describe('docs/cli/quickstart.md (#445)', () => {
  const quickstart = readFileSync('../docs/cli/quickstart.md', 'utf8');
  // The commands in code blocks (`puls3 …` lines), and the ones written inline
  // in the text (`` `puls3 …` ``), such as `studio update` in step 5.
  const commands = [
    ...[...quickstart.matchAll(/^puls3 (.+)$/gm)].map((m) => m[1]!.replace(/;.*$/, '')),
    ...[...quickstart.matchAll(/`puls3 ([^`]+)`/g)].map((m) => m[1]!),
  ];

  test('runs commands, and every one is in the reference with the same flags', () => {
    const documented = new Set(commandsInReference());
    assert.ok(commands.length >= 8, `only ${commands.length} commands`);
    for (const line of commands) {
      if (line.trim() === '--help') continue; // a global option, in the reference's table
      const words = line.replace(/^--json /, '').split(' ');
      const name = command(words.slice(0, 2).join(' '));
      assert.ok(documented.has(name), `${name} is not in the reference`);
      // Only this command's own section counts: its heading and its text, up
      // to the next heading. A flag that only another command documents fails.
      const section = sectionOf(name);
      for (const flag of line.match(/--[a-z-]+/g) ?? []) {
        if (flag === '--json') continue;
        assert.ok(section.includes(flag), `${flag} is not in the section of ${name}`);
      }
    }
  });

  test('holds no secret, seed or token', () => {
    assert.doesNotMatch(quickstart, /\bS[A-Z2-7]{55}\b/);
    // The "Session ≠ key" box may name the prefix (`sajrt:…`), but no real
    // refresh token, which goes on with its encoded parts.
    assert.doesNotMatch(quickstart, /sajrt:[A-Za-z0-9+/=]{4,}/);
  });

  test('the reference and the README link it', () => {
    assert.ok(reference.includes('(quickstart.md)'));
    assert.ok(readFileSync('../README.md', 'utf8').includes('(docs/cli/quickstart.md)'));
  });
});
