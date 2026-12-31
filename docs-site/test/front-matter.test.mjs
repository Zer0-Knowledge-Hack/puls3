import assert from 'node:assert/strict';
import test from 'node:test';

import config from '../docusaurus.config.mjs';

const parse = (content) =>
  config.markdown.parseFrontMatter({
    defaultParseFrontMatter: async () => ({ frontMatter: {}, content }),
  });

test('a generated page starts with its title, not with its comment', async () => {
  const { content } = await parse('<!-- Generated. Do not edit. -->\n\n# MCP tools\n\nText <!-- kept -->\n');
  assert.equal(content, '# MCP tools\n\nText <!-- kept -->\n');
});

test('any other page stays as it is', async () => {
  const page = '# Title\n\n<!-- kept -->\n';
  assert.equal((await parse(page)).content, page);
});
