import assert from 'node:assert/strict';
import test from 'node:test';

import { toReferenceBlocks } from '../plugins/reference-blocks.mjs';

const el = (tagName, ...children) => ({ type: 'element', tagName, properties: {}, children });
const text = (value) => ({ type: 'text', value });
const command = (name) => el('h3', el('code', text(name)));

test('wraps each command and its content in a block that ends at the next section', () => {
  const tree = {
    type: 'root',
    children: [el('h2', text('Commands')), command('a'), el('p'), command('b'), el('h2', text('Environment')), el('p')],
  };
  toReferenceBlocks(tree);
  assert.deepEqual(
    tree.children.map((node) => node.tagName),
    ['h2', 'div', 'div', 'h2', 'p'],
  );
  assert.deepEqual(
    tree.children[1].children.map((node) => node.tagName),
    ['h3', 'p'],
  );
});

test('keeps a plain sub-heading outside the blocks', () => {
  const tree = { type: 'root', children: [el('h3', text('Notes')), el('p')] };
  toReferenceBlocks(tree);
  assert.deepEqual(
    tree.children.map((node) => node.tagName),
    ['h3', 'p'],
  );
});

test('moves the type into the description of an options table only', () => {
  const table = (...titles) =>
    el(
      'table',
      el('thead', el('tr', ...titles.map((title) => el('th', text(title))))),
      el('tbody', el('tr', ...['--json', 'boolean', 'Print JSON'].map((value) => el('td', text(value))))),
    );
  const options = table('Option', 'Type', 'Description');
  const spanish = table('Opción', 'Tipo', 'Descripción');
  const other = table('Exit', 'Code', 'When');
  toReferenceBlocks({ type: 'root', children: [options, spanish, other] });
  assert.deepEqual(spanish.properties.className, ['p3-options']);
  assert.deepEqual(options.properties.className, ['p3-options']);
  assert.equal(options.children[1].children[0].children[2].children[0].children[0].value, 'boolean. ');
  assert.equal(other.properties.className, undefined);
});
