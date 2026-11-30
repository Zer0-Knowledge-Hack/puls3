/**
 * A small command-line parser with the behavior of Dart's `package:args` that
 * the Dart CLI relied on, so commands, flags and errors stay as
 * `docs/cli/reference.md` documents them.
 *
 * - Options are `--name value` or `--name=value`; flags are `--name`; `-h` is
 *   `--help`. Each level (global, group, command) knows only its own options.
 * - Options may follow positional arguments; `--` ends option parsing.
 * - A repeated option keeps its last value.
 */

export interface OptionSpec {
  name: string;
  valueHelp: string;
  help: string;
}

export interface CommandSpec {
  options: readonly OptionSpec[];
  flags: readonly { name: string; help: string }[];
  commands: Readonly<Record<string, CommandSpec>>;
}

export interface ParsedLevel {
  name: string | null;
  options: Map<string, string>;
  flags: Set<string>;
  rest: string[];
  command: ParsedLevel | null;
}

export class UsageError extends Error {
  override readonly name = 'UsageError';
}

export function spec(
  options: readonly OptionSpec[] = [],
  commands: Readonly<Record<string, CommandSpec>> = {},
  flags: readonly { name: string; help: string }[] = [],
): CommandSpec {
  return { options, flags, commands };
}

/** Parses [args] against [root]. Throws [UsageError] with Dart's messages. */
export function parseArgs(args: readonly string[], root: CommandSpec): ParsedLevel {
  return parseLevel(args, 0, root, null).level;
}

function parseLevel(
  args: readonly string[],
  start: number,
  level: CommandSpec,
  name: string | null,
): { level: ParsedLevel; end: number } {
  const parsed: ParsedLevel = { name, options: new Map(), flags: new Set(), rest: [], command: null };
  let i = start;
  let optionsDone = false;
  while (i < args.length) {
    const arg = args[i]!;
    if (!optionsDone && arg === '--') {
      optionsDone = true;
      i++;
      continue;
    }
    if (!optionsDone && (arg === '-h' || arg === '--help')) {
      parsed.flags.add('help');
      i++;
      continue;
    }
    if (!optionsDone && arg.startsWith('--') && arg.length > 2) {
      const body = arg.slice(2);
      const eq = body.indexOf('=');
      const key = eq < 0 ? body : body.slice(0, eq);
      const option = level.options.find((o) => o.name === key);
      if (option !== undefined) {
        if (eq >= 0) {
          parsed.options.set(key, body.slice(eq + 1));
          i++;
        } else {
          const value = args[i + 1];
          if (value === undefined) throw new UsageError(`Missing argument for "--${key}".`);
          parsed.options.set(key, value);
          i += 2;
        }
        continue;
      }
      if (eq < 0 && level.flags.some((f) => f.name === key)) {
        parsed.flags.add(key);
        i++;
        continue;
      }
      throw new UsageError(`Could not find an option named "--${key}".`);
    }
    if (!optionsDone && arg.startsWith('-') && arg.length > 1 && arg !== '-') {
      throw new UsageError(`Could not find an option or flag "${arg}".`);
    }
    // A command name, while no positional argument came before it.
    const child = level.commands[arg];
    if (child !== undefined && parsed.rest.length === 0 && parsed.command === null) {
      const sub = parseLevel(args, i + 1, child, arg);
      parsed.command = sub.level;
      return { level: parsed, end: sub.end };
    }
    parsed.rest.push(arg);
    i++;
  }
  return { level: parsed, end: i };
}

/** The `Options:` block of the usage, as `ArgParser.usage` prints it. */
export function optionsUsage(root: CommandSpec): string {
  const rows: [string, string][] = [['-h, --help', 'Print this usage.']];
  for (const o of root.options) rows.push([`    --${o.name}=<${o.valueHelp}>`, o.help]);
  for (const f of root.flags) rows.push([`    --${f.name}`, f.help]);
  const width = Math.max(...rows.map(([left]) => left.length)) + 4;
  return rows.map(([left, right]) => `${left.padEnd(width)}${right}`.trimEnd()).join('\n');
}
