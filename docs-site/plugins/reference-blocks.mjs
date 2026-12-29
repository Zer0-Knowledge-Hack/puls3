// The reference layout (D03): each command, function or tool of a reference
// page becomes a bordered block, and an "Option | Type | Description" table
// can drop its type column when compact (the type moves into the description).
const OPTIONS_HEADERS = ['Option|Type|Description', 'Opción|Tipo|Descripción'];

const element = (tagName, className, children) => ({
  type: 'element',
  tagName,
  properties: { className: [className] },
  children,
});

const textOf = (node) => node.value ?? (node.children ?? []).map(textOf).join('');

const elements = (node, tagName) => (node.children ?? []).filter((child) => child.tagName === tagName);

const level = (node) => (/^h[1-6]$/.test(node.tagName ?? '') ? Number(node.tagName[1]) : undefined);

const startsItem = (node) => node.tagName === 'h3' && elements(node, 'code').length > 0;

function markOptionsTable(table) {
  const head = elements(table, 'thead')[0];
  const titles = head ? elements(elements(head, 'tr')[0], 'th').map((cell) => textOf(cell).trim()) : [];
  if (!OPTIONS_HEADERS.includes(titles.join('|'))) return;
  table.properties = { ...table.properties, className: ['p3-options'] };
  for (const row of elements(elements(table, 'tbody')[0] ?? {}, 'tr')) {
    const [, type, description] = elements(row, 'td');
    description?.children.unshift(element('span', 'p3-options__type', [{ type: 'text', value: `${textOf(type)}. ` }]));
  }
}

export function toReferenceBlocks(tree) {
  const output = [];
  let block;
  for (const node of tree.children) {
    if (level(node) <= 3) block = undefined;
    if (startsItem(node)) {
      block = element('div', 'p3-command-block', []);
      output.push(block);
    }
    if (node.tagName === 'table') markOptionsTable(node);
    (block ? block.children : output).push(node);
  }
  tree.children = output;
}

export default function referenceBlocks() {
  return (tree, file) => {
    if (/[\\/](reference|commands)\.md$/.test(file.path)) toReferenceBlocks(tree);
  };
}
