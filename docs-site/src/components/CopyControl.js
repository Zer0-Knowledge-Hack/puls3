import { translate } from '@docusaurus/Translate';

import Icon from './Icon';
import useCopy from './useCopy';

export default function CopyControl({ text, className }) {
  const [copied, copy] = useCopy(text);
  const label = copied
    ? translate({ id: 'theme.CodeBlock.copied', message: 'Copied' })
    : translate({ id: 'theme.CodeBlock.copyButtonAriaLabel', message: 'Copy code to clipboard' });
  return (
    <button type="button" className={`p3-copy ${className ?? ''}`} aria-label={label} title={label} onClick={copy}>
      <Icon name={copied ? 'check' : 'copy'} size={18} />
      {copied && <span aria-live="polite">{translate({ id: 'theme.CodeBlock.copied', message: 'Copied' })}</span>}
    </button>
  );
}
