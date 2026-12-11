import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { promises as fs } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { afterEach, beforeEach, describe, it } from 'node:test';
import { inspect } from 'node:util';

import { Puls3ApiError, Puls3NetworkError } from '../src/errors.js';
import {
  acrossProcesses,
  CliSession,
  defaultLockTiming,
  defaultSessionFile,
  type LockFs,
  type RefreshCall,
  type RefreshedTokens,
} from '../src/session.js';
import { fakeFetch, ok } from './support.js';

const hour = 3_600_000;
const now = new Date('2026-11-24T12:00:00.000Z');

let dir: string;
let file: string;

beforeEach(async () => {
  dir = await fs.mkdtemp(join(tmpdir(), 'puls3-session-'));
  file = join(dir, 'puls3', 'node-session.json');
});

afterEach(async () => {
  await fs.rm(dir, { recursive: true, force: true });
});

describe('the cross-process session lock (#424)', () => {
  const lockDir = () => `${file}.lock.d`;
  const old = new Date(Date.now() - 5 * 60_000);

  /** A lock left by a program that died: its directory, five minutes old. */
  async function staleLock(): Promise<void> {
    await fs.mkdir(lockDir(), { recursive: true });
    await fs.writeFile(join(lockDir(), 'owner'), 'dead-program');
    await fs.utimes(join(lockDir(), 'owner'), old, old);
    await fs.utimes(lockDir(), old, old);
  }

  it('lets only one program take over a stale lock, even when several find it at once', async () => {
    await fs.mkdir(dirname(file), { recursive: true });
    await staleLock();
    const log = join(dir, 'log.txt');
    // The compiled module next to this compiled test (build-test/src/session.js).
    const session = new URL('../src/session.js', import.meta.url).href;
    const script = join(dir, 'holder.mjs');
    await fs.writeFile(
      script,
      [
        `import { appendFile } from 'node:fs/promises';`,
        `import { acrossProcesses } from ${JSON.stringify(session)};`,
        `const [file, log, id, start] = process.argv.slice(2);`,
        // All programs reach the stale lock at the same moment.
        `await new Promise((r) => setTimeout(r, Number(start) - Date.now()));`,
        `await acrossProcesses(file, async () => {`,
        `  await appendFile(log, 'in ' + id + '\\n');`,
        `  await new Promise((r) => setTimeout(r, 150));`,
        `  await appendFile(log, 'out ' + id + '\\n');`,
        `});`,
      ].join('\n'),
    );
    const start = String(Date.now() + 2_000);
    const programs = Array.from(
      { length: 6 },
      (_, id) =>
        new Promise<number>((resolve, reject) => {
          const child = spawn(process.execPath, [script, file, log, String(id), start], { stdio: 'inherit' });
          child.on('error', reject);
          child.on('exit', (code) => resolve(code ?? 1));
        }),
    );
    assert.deepEqual(await Promise.all(programs), [0, 0, 0, 0, 0, 0]);

    const lines = (await fs.readFile(log, 'utf8')).trim().split('\n');
    assert.equal(lines.length, 12);
    for (let i = 0; i < lines.length; i += 2) {
      const [inside, id] = lines[i]!.split(' ');
      assert.equal(inside, 'in', `line ${i}: ${lines.join(' | ')}`);
      assert.equal(lines[i + 1], `out ${id}`, `two programs held the lock at once: ${lines.join(' | ')}`);
    }
  });

  it('never takes the lock from a holder that is still alive, however long it runs', async () => {
    await fs.mkdir(dirname(file), { recursive: true });
    const timing = { staleMs: 300, heartbeatMs: 50, waitMs: 5_000 };
    const events: string[] = [];
    const holder = acrossProcesses(
      file,
      async () => {
        events.push('a in');
        await new Promise((r) => setTimeout(r, 1_000));
        events.push('a out');
      },
      timing,
    );
    await new Promise((r) => setTimeout(r, 50));
    const waiter = acrossProcesses(file, async () => void events.push('b in'), timing);
    await Promise.all([holder, waiter]);
    assert.deepEqual(events, ['a in', 'a out', 'b in']);
  });

  it('a live holder keeps the lock directory fresh too, for 0.1.0 programs that age it by the directory', async () => {
    await fs.mkdir(dirname(file), { recursive: true });
    let before = 0;
    let after = 0;
    await acrossProcesses(
      file,
      async () => {
        await fs.utimes(lockDir(), old, old);
        before = (await fs.stat(lockDir())).mtimeMs;
        await new Promise((r) => setTimeout(r, 200));
        after = (await fs.stat(lockDir())).mtimeMs;
      },
      { staleMs: 1_000, heartbeatMs: 40, waitMs: 5_000 },
    );
    assert.ok(after > before + 60_000, `the heartbeat touched the directory (${before} -> ${after})`);
  });

  it('a stale takeover lock left by a program that died is cleared, and the stale lock taken', async () => {
    await fs.mkdir(dirname(file), { recursive: true });
    await staleLock();
    await fs.mkdir(`${lockDir()}.takeover`);
    await fs.utimes(`${lockDir()}.takeover`, old, old);
    let ran = false;
    await acrossProcesses(file, async () => void (ran = true), { staleMs: 1_000, heartbeatMs: 100, waitMs: 5_000 });
    assert.ok(ran);
    await assert.rejects(fs.stat(`${lockDir()}.takeover`), { code: 'ENOENT' });
  });

  it('by default, waits longer than a dead lock takes to go stale (#438, S5)', () => {
    const { staleMs, heartbeatMs, waitMs } = defaultLockTiming;
    assert.ok(waitMs > staleMs + heartbeatMs, `wait ${waitMs} ms, stale ${staleMs} ms, heartbeat ${heartbeatMs} ms`);
  });

  /** The default timing, 200 times faster, so a test runs in under a second. */
  const scaled = {
    staleMs: defaultLockTiming.staleMs / 200,
    heartbeatMs: defaultLockTiming.heartbeatMs / 200,
    waitMs: defaultLockTiming.waitMs / 200,
  };

  const errno = (code: string, path: string) => Object.assign(new Error(`${code}: mkdir '${path}'`), { code });

  /** Directory operations whose takeover `mkdir` fails with [code] while [refuse] says so. */
  function refusingTakeover(code: string, refuse: () => boolean = () => true): LockFs {
    return {
      mkdir: async (path) => {
        if (path.endsWith('.takeover') && refuse()) throw errno(code, path);
        return fs.mkdir(path);
      },
      rename: (from, to) => fs.rename(from, to),
    };
  }

  it('with the default timing, a waiter takes over the lock of a program that just died, once it is stale (#438, S5)', async () => {
    await fs.mkdir(dirname(file), { recursive: true });
    // A holder that died a moment ago: a fresh owner file that no heartbeat will touch again.
    await fs.mkdir(lockDir());
    await fs.writeFile(join(lockDir(), 'owner'), 'just-died');
    const start = Date.now();
    let ran = false;
    await acrossProcesses(file, async () => void (ran = true), scaled);
    assert.ok(ran);
    assert.ok(Date.now() - start >= scaled.staleMs, 'it waited for the lock to go stale');
  });

  it('with the default timing, a live holder keeps its lock for longer than the whole wait (#438, S5)', async () => {
    await fs.mkdir(dirname(file), { recursive: true });
    const holder = acrossProcesses(
      file,
      async () => {
        const token = await fs.readFile(join(lockDir(), 'owner'), 'utf8');
        await new Promise((r) => setTimeout(r, scaled.waitMs * 2));
        assert.equal(await fs.readFile(join(lockDir(), 'owner'), 'utf8'), token, 'the holder lost its lock');
      },
      scaled,
    );
    await new Promise((r) => setTimeout(r, 20));
    await assert.rejects(
      acrossProcesses(file, async () => undefined, scaled),
      /Timed out waiting for the session lock/,
    );
    await holder;
    await assert.rejects(fs.stat(lockDir()), { code: 'ENOENT' });
  });

  for (const code of ['EPERM', 'EACCES']) {
    it(`a takeover the system keeps refusing with ${code} names the refusal when the wait ends (#438, S6)`, async () => {
      await fs.mkdir(dirname(file), { recursive: true });
      await staleLock();
      await assert.rejects(
        acrossProcesses(
          file,
          async () => undefined,
          { staleMs: 1_000, heartbeatMs: 100, waitMs: 200 },
          refusingTakeover(code),
        ),
        (error: unknown) => {
          assert.equal(
            (error as Error).message,
            `Timed out waiting for the session lock ${lockDir()}; the system refused to take over its stale lock (${code})`,
          );
          return true;
        },
      );
    });
  }

  it('a wait that ends on a live lock keeps the plain timeout text (#438, S6)', async () => {
    await fs.mkdir(dirname(file), { recursive: true });
    await fs.mkdir(lockDir());
    await fs.writeFile(join(lockDir(), 'owner'), 'live');
    await assert.rejects(
      acrossProcesses(file, async () => undefined, { staleMs: 60_000, heartbeatMs: 100, waitMs: 150 }),
      (error: unknown) => {
        assert.equal((error as Error).message, `Timed out waiting for the session lock ${lockDir()}`);
        return true;
      },
    );
  });

  it('a refusal is not blamed once the lock it was for is live again (#438, S6)', async () => {
    await fs.mkdir(dirname(file), { recursive: true });
    await staleLock();
    let refusedOnce = false;
    const once = refusingTakeover('EPERM', () => {
      if (refusedOnce) return false;
      refusedOnce = true;
      // Meanwhile another program takes the lock, and stays alive.
      void fs.writeFile(join(lockDir(), 'owner'), 'another-live-program');
      return true;
    });
    await assert.rejects(
      acrossProcesses(file, async () => undefined, { staleMs: 1_000, heartbeatMs: 100, waitMs: 200 }, once),
      (error: unknown) => {
        assert.ok(refusedOnce, 'the refusal was staged');
        assert.equal((error as Error).message, `Timed out waiting for the session lock ${lockDir()}`);
        return true;
      },
    );
  });

  it('a fresh takeover moved by mistake and not put back leaves no stray directory (#438, S7)', async () => {
    await fs.mkdir(dirname(file), { recursive: true });
    await staleLock();
    const takeover = `${lockDir()}.takeover`;
    await fs.mkdir(takeover);
    await fs.utimes(takeover, old, old);
    let moved: string | null = null;
    const racing: LockFs = {
      mkdir: (path) => fs.mkdir(path),
      rename: async (from, to) => {
        if (from === takeover && moved === null) {
          // Between the stat and the rename, the stale takeover was replaced by a fresh one.
          await fs.rm(takeover, { recursive: true });
          await fs.mkdir(takeover);
          moved = to;
          return fs.rename(from, to);
        }
        if (from === moved) {
          // Between the two renames, a third program took the takeover name. The real
          // rename then fails on Windows, and replaces the empty directory elsewhere.
          await fs.mkdir(takeover);
        }
        return fs.rename(from, to);
      },
    };
    let ran = false;
    await acrossProcesses(
      file,
      async () => void (ran = true),
      { staleMs: 1_000, heartbeatMs: 100, waitMs: 2_000 },
      racing,
    );
    assert.ok(moved !== null, 'the race was staged');
    assert.ok(ran);
    const stray = (await fs.readdir(dirname(file))).filter((name) => name.includes('.takeover.'));
    assert.deepEqual(stray, []);
  });

  describe('an owner file that cannot be read (#438, S8)', () => {
    /** An owner that cannot be read: a directory where the file should be. */
    async function unreadableOwner(path = lockDir()): Promise<void> {
      await fs.mkdir(join(path, 'owner'), { recursive: true });
    }

    it('counts as alive however old it is, so the lock is never taken over', async () => {
      await fs.mkdir(dirname(file), { recursive: true });
      await unreadableOwner();
      await fs.utimes(join(lockDir(), 'owner'), old, old);
      await fs.utimes(lockDir(), old, old);
      await assert.rejects(
        acrossProcesses(file, async () => undefined, { staleMs: 100, heartbeatMs: 50, waitMs: 300 }),
        /Timed out waiting for the session lock/,
      );
      await assert.rejects(fs.stat(`${lockDir()}.takeover`), { code: 'ENOENT' });
      assert.ok((await fs.stat(join(lockDir(), 'owner'))).isDirectory(), 'the lock was left in place');
    });

    it('read again under the takeover lock, keeps the lock it was about to remove', async () => {
      await fs.mkdir(dirname(file), { recursive: true });
      await staleLock();
      // The owner turns unreadable between the first read and the one under the takeover lock.
      const turning: LockFs = {
        mkdir: async (path) => {
          const made = await fs.mkdir(path);
          if (path.endsWith('.takeover')) {
            await fs.rm(join(lockDir(), 'owner'));
            await unreadableOwner();
          }
          return made;
        },
        rename: (from, to) => fs.rename(from, to),
      };
      await assert.rejects(
        acrossProcesses(file, async () => undefined, { staleMs: 1_000, heartbeatMs: 100, waitMs: 150 }, turning),
        /Timed out waiting for the session lock/,
      );
      assert.ok((await fs.stat(join(lockDir(), 'owner'))).isDirectory(), 'the lock was left in place');
      await assert.rejects(fs.stat(`${lockDir()}.takeover`), { code: 'ENOENT' });
    });

    it('on release, is read again until it can be, and our own lock is then removed', async (t) => {
      await fs.mkdir(dirname(file), { recursive: true });
      const owner = join(lockDir(), 'owner');
      const readFile = fs.readFile;
      let refused = 0;
      await acrossProcesses(file, async () => {
        // The owner file is refused for its next three reads, as Windows
        // refuses a file another program is writing (EBUSY), then read as
        // usual. It is never removed or replaced, so no read can find it
        // missing (#473: removing it and writing it back left a moment with
        // no owner, which ends the retries as a lock that is gone).
        // session.ts reads through this same `promises` object.
        t.mock.method(fs, 'readFile', (async (...args: Parameters<typeof fs.readFile>) => {
          if (String(args[0]) === owner && refused < 3) {
            refused++;
            throw Object.assign(new Error(`EBUSY: resource busy or locked, open '${owner}'`), { code: 'EBUSY' });
          }
          return readFile.apply(fs, args);
        }) as typeof fs.readFile);
      });
      // Read again after each refusal, then removed because it is ours.
      assert.equal(refused, 3);
      await assert.rejects(fs.stat(lockDir()), { code: 'ENOENT' });
    });

    it('on release, is left in place when it never becomes readable', async () => {
      await fs.mkdir(dirname(file), { recursive: true });
      await acrossProcesses(file, async () => {
        const owner = join(lockDir(), 'owner');
        await fs.rm(owner);
        await fs.mkdir(owner);
      });
      assert.ok((await fs.stat(join(lockDir(), 'owner'))).isDirectory());
    });
  });

  it('a holder whose lock was taken over leaves the new owner’s lock in place', async () => {
    await fs.mkdir(dirname(file), { recursive: true });
    await acrossProcesses(file, async () => {
      // Another program took the lock over (as after a stale takeover).
      await fs.rm(lockDir(), { recursive: true, force: true });
      await fs.mkdir(lockDir());
      await fs.writeFile(join(lockDir(), 'owner'), 'another-program');
    });
    assert.equal(await fs.readFile(join(lockDir(), 'owner'), 'utf8'), 'another-program');
  });
});

/** A server that rotates `rt-N` to `rt-N+1` and gives `at-N+1`. */
function rotatingServer(): { refresh: RefreshCall; presented: string[] } {
  const presented: string[] = [];
  return {
    presented,
    refresh: async (token): Promise<RefreshedTokens> => {
      presented.push(token);
      const n = Number(token.split('-')[1]) + 1;
      return {
        accessToken: `at-${n}`,
        accessTokenExpiresAt: new Date(now.getTime() + hour),
        refreshToken: `rt-${n}`,
      };
    },
  };
}

async function saved(): Promise<Record<string, unknown>> {
  return JSON.parse(await fs.readFile(file, 'utf8')) as Record<string, unknown>;
}

describe('CliSession', () => {
  it('is null with neither a seed nor a saved session', async () => {
    assert.equal(await CliSession.load(file, { refresh: rotatingServer().refresh }), null);
  });

  it('seeds the file, refreshes on first use and saves the rotated token as 0600', async () => {
    const server = rotatingServer();
    const session = (await CliSession.load(file, { seed: 'rt-0', refresh: server.refresh, now: () => now }))!;

    assert.equal(await session.authorization(), 'Bearer at-1');

    assert.deepEqual(server.presented, ['rt-0']);
    assert.deepEqual(await saved(), {
      seed: 'rt-0',
      refreshToken: 'rt-1',
      accessToken: 'at-1',
      accessTokenExpiresAt: new Date(now.getTime() + hour).toISOString(),
    });
    if (process.platform !== 'win32') {
      assert.equal((await fs.stat(file)).mode & 0o777, 0o600);
    }
  });

  it('keeps a valid access token, and refreshes one about to expire', async () => {
    const server = rotatingServer();
    let clock = now;
    const session = (await CliSession.load(file, { seed: 'rt-0', refresh: server.refresh, now: () => clock }))!;

    await session.authorization();
    await session.authorization();
    assert.deepEqual(server.presented, ['rt-0']);

    clock = new Date(now.getTime() + hour - 10_000);
    assert.equal(await session.authorization(), 'Bearer at-2');
    assert.deepEqual(server.presented, ['rt-0', 'rt-1']);
  });

  it('presents each refresh token once when calls race', async () => {
    const server = rotatingServer();
    const session = (await CliSession.load(file, { seed: 'rt-0', refresh: server.refresh, now: () => now }))!;

    const headers = await Promise.all([session.authorization(), session.authorization(), session.refresh(true)]);

    assert.equal(headers[0], 'Bearer at-1');
    assert.equal(new Set(server.presented).size, server.presented.length, 'no token presented twice');
  });

  it('takes the tokens another program rotated instead of reusing its own', async () => {
    const server = rotatingServer();
    const a = (await CliSession.load(file, { seed: 'rt-0', refresh: server.refresh, now: () => now }))!;
    const b = (await CliSession.load(file, { refresh: server.refresh, now: () => now }))!;

    await a.authorization();
    assert.equal(await b.authorization(), 'Bearer at-1');

    assert.deepEqual(server.presented, ['rt-0']);
  });

  it('resumes from the file after a restart', async () => {
    const server = rotatingServer();
    await (await CliSession.load(file, { seed: 'rt-0', refresh: server.refresh, now: () => now }))!.authorization();

    const later = new Date(now.getTime() + 2 * hour);
    const restarted = (await CliSession.load(file, { seed: 'rt-0', refresh: server.refresh, now: () => later }))!;

    assert.equal(await restarted.authorization(), 'Bearer at-2');
    assert.deepEqual(server.presented, ['rt-0', 'rt-1'], 'the old seed is not presented again');
  });

  it('a new seed replaces the saved session', async () => {
    const server = rotatingServer();
    await (await CliSession.load(file, { seed: 'rt-0', refresh: server.refresh, now: () => now }))!.authorization();

    const reseeded = (await CliSession.load(file, { seed: 'rt-10', refresh: server.refresh, now: () => now }))!;

    assert.equal(await reseeded.authorization(), 'Bearer at-11');
  });

  it('a refused session removes the file and stops refreshing', async () => {
    let calls = 0;
    const refresh: RefreshCall = async () => {
      calls++;
      throw new Puls3ApiError('RefreshTokenExpiredException', null, null);
    };
    const session = (await CliSession.load(file, { seed: 'rt-0', refresh, now: () => now }))!;

    assert.equal(await session.refresh(false), 'failedUnauthorized');
    assert.equal(session.isUsable, false);
    assert.equal(await session.authorization(), null);
    assert.equal(calls, 1);
    await assert.rejects(fs.stat(file), { code: 'ENOENT' });
  });

  it('an unreachable server keeps the session for the next try', async () => {
    let fail = true;
    const server = rotatingServer();
    const refresh: RefreshCall = async (token) => {
      if (fail) throw new Puls3NetworkError('Could not reach the puls3 server');
      return server.refresh(token);
    };
    const session = (await CliSession.load(file, { seed: 'rt-0', refresh, now: () => now }))!;

    assert.equal(await session.refresh(false), 'failedOther');
    assert.equal(session.isUsable, true);
    fail = false;
    assert.equal(await session.authorization(), 'Bearer at-1');
  });

  it('shows no token in toString, JSON or inspect', async () => {
    const session = (await CliSession.load(file, {
      seed: 'rt-secret-0',
      refresh: rotatingServer().refresh,
      now: () => now,
    }))!;
    await session.authorization().catch(() => undefined);

    for (const text of [
      String(session),
      JSON.stringify({ session }),
      inspect(session, { showHidden: true, depth: 5 }),
    ]) {
      assert.doesNotMatch(text, /rt-|at-/, text);
    }
  });

  it('open() refreshes through jwtRefresh.refreshAccessToken, anonymously', async () => {
    const { fetch, sent } = fakeFetch(
      ok({
        authStrategy: 'jwt',
        token: 'at-1',
        tokenExpiresAt: new Date(Date.now() + hour).toISOString(),
        refreshToken: 'rt-1',
        authUserId: '00000000-0000-0000-0000-000000000000',
        scopeNames: [],
      }),
    );
    const session = (await CliSession.open('http://localhost:8080', {
      environment: { PULS3_NODE_SESSION_FILE: file, PULS3_REFRESH_TOKEN: 'rt-0' },
      fetch,
    }))!;

    assert.equal(await session.authorization(), 'Bearer at-1');
    assert.equal(sent[0]!.url, 'http://localhost:8080/jwtRefresh/refreshAccessToken');
    assert.deepEqual(sent[0]!.body, { refreshToken: 'rt-0' });
    assert.equal(sent[0]!.headers['authorization'], undefined);
  });

  it('open() treats a refused refresh token as the end of the session', async () => {
    const { fetch: refusing } = fakeFetch({
      status: 400,
      body: JSON.stringify({ className: 'serverpod_auth_core.RefreshTokenInvalidSecretException', data: {} }),
    });
    const session = (await CliSession.open('http://localhost:8080', {
      environment: { PULS3_NODE_SESSION_FILE: file, PULS3_REFRESH_TOKEN: 'rt-0' },
      fetch: refusing,
    }))!;

    assert.equal(await session.refresh(true), 'failedUnauthorized');
    assert.equal(session.isUsable, false);
  });
});

describe('defaultSessionFile', () => {
  it('prefers PULS3_NODE_SESSION_FILE, then XDG_CONFIG_HOME, then HOME', () => {
    assert.equal(defaultSessionFile({ PULS3_NODE_SESSION_FILE: '/x/s.json', HOME: '/h' }, 'linux'), '/x/s.json');
    assert.equal(
      defaultSessionFile({ XDG_CONFIG_HOME: '/c', HOME: '/h' }, 'linux'),
      join('/c', 'puls3', 'node-session.json'),
    );
    assert.equal(defaultSessionFile({ HOME: '/h' }, 'linux'), join('/h', '.config', 'puls3', 'node-session.json'));
    assert.equal(defaultSessionFile({}, 'linux'), null);
  });

  it('is not the Dart CLI session file', () => {
    assert.doesNotMatch(defaultSessionFile({ HOME: '/h' }, 'linux')!, /[/\\]session\.json$/);
    assert.equal(defaultSessionFile({ PULS3_SESSION_FILE: '/dart/session.json' }, 'linux'), null);
  });

  it('uses APPDATA on Windows', () => {
    assert.equal(
      defaultSessionFile({ APPDATA: 'C:\\U\\AppData' }, 'win32'),
      join('C:\\U\\AppData', 'puls3', 'node-session.json'),
    );
  });
});
