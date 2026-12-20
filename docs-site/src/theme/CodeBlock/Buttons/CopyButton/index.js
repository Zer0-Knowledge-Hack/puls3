import { useCodeBlockContext } from '@docusaurus/theme-common/internal';

import CopyControl from '@site/src/components/CopyControl';

export default function CopyButton({ className }) {
  const { metadata } = useCodeBlockContext();
  return <CopyControl text={metadata.code} className={className} />;
}
