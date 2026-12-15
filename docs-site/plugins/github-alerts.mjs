// Turns a GitHub "> [!IMPORTANT]" alert into the "Important" (danger) callout,
// so one markdown source renders as a callout on github.com and on the site.
const MARKER = /^\[!IMPORTANT\][ \t]*\n?/;

export default function githubAlerts() {
  return (tree) => {
    const visit = (node) => {
      const text = node.type === 'blockquote' ? node.children[0]?.children?.[0] : undefined;
      if (text?.type === 'text' && MARKER.test(text.value)) {
        text.value = text.value.replace(MARKER, '');
        node.type = 'containerDirective';
        node.name = 'danger';
        node.attributes = {};
      }
      node.children?.forEach(visit);
    };
    visit(tree);
  };
}
