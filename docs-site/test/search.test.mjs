import assert from 'node:assert/strict';
import test from 'node:test';

import { groupBySection, pageUrl } from '../search.mjs';

test('links results to clean URLs', () => {
  assert.equal(pageUrl('/es/cli/reference.html#catalog'), '/es/cli/reference#catalog');
  assert.equal(pageUrl('/index.html'), '/');
});

test('groups results by section in the order of the best match', () => {
  const result = (section, url) => ({ url, meta: { section } });
  const groups = groupBySection([result('MCP', 'a'), result('CLI', 'b'), result('MCP', 'c')]);
  assert.deepEqual(
    groups.map(([section, items]) => [section, items.map((item) => item.url)]),
    [
      ['MCP', ['a', 'c']],
      ['CLI', ['b']],
    ],
  );
});
