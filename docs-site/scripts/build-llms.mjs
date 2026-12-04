// Writes static/llms.txt, the machine-readable index of the published pages.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { SECTION_PAGES, SECTIONS } from '../sections.mjs';

const siteDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const url = (process.env.PULS3_DOCS_URL || 'https://docs.puls3.org').replace(/\/$/, '');

const sections = SECTIONS.map((id) => {
  const dir = path.join(siteDir, '..', 'docs', id);
  const pages = fs
    .readdirSync(dir)
    .filter((file) => file.endsWith('.md'))
    .sort()
    .map((file) => {
      const title = fs.readFileSync(path.join(dir, file), 'utf8').match(/^# (.+)$/m)?.[1] ?? file;
      return `- [${title.trim()}](${url}/${id}/${file.slice(0, -3)})`;
    });
  return `## ${SECTION_PAGES[id].label}\n\n${pages.join('\n')}`;
});

fs.mkdirSync(path.join(siteDir, 'static'), { recursive: true });
fs.writeFileSync(
  path.join(siteDir, 'static', 'llms.txt'),
  `# puls3 Docs\n\n> Developer documentation of the puls3 SDK, CLI, MCP server and Studio.\n\n${sections.join('\n\n')}\n`,
);
