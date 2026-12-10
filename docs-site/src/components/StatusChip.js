import { translate } from '@docusaurus/Translate';

const LABELS = {
  beta: () => translate({ id: 'puls3.chip.beta', message: 'Beta 0.x' }),
  experimental: () => translate({ id: 'puls3.chip.experimental', message: 'Experimental 0.x' }),
  deprecated: () => translate({ id: 'puls3.chip.deprecated', message: 'Deprecated' }),
};

export default function StatusChip({ status }) {
  return <span className={`p3-chip p3-chip--${status}`}>{LABELS[status]()}</span>;
}
