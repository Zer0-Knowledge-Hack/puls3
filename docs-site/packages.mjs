// What the site states about each package. Versions come from the package
// manifests at build time; an unreadable manifest leaves the version out.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

/** The directory of the npm package each docs section describes. */
export const PACKAGE_DIRS = { sdk: 'puls3_sdk_ts', cli: 'puls3_cli_ts', mcp: 'puls3_mcp_ts' };

const REPO_DIR = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

function manifestVersion(repoDir, manifest) {
  try {
    return JSON.parse(fs.readFileSync(path.join(repoDir, manifest), 'utf8')).version ?? null;
  } catch {
    return null;
  }
}

export function readPackages(repoDir = REPO_DIR) {
  const version = (section) => manifestVersion(repoDir, `${PACKAGE_DIRS[section]}/package.json`);
  return {
    studio: { name: 'Studio', status: 'beta', version: null, command: 'https://puls3.org/#/studio' },
    sdk: {
      name: '@puls3_org/sdk',
      status: 'beta',
      version: version('sdk'),
      command: 'npm install @puls3_org/sdk',
    },
    cli: {
      name: '@puls3_org/cli',
      status: 'beta',
      version: version('cli'),
      command: 'npm install -g @puls3_org/cli',
    },
    mcp: {
      name: '@puls3_org/mcp',
      status: 'experimental',
      version: version('mcp'),
      command: 'git clone https://github.com/Zer0-Knowledge-Hack/puls3.git',
    },
  };
}
