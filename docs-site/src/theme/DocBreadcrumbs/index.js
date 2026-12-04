import Translate from '@docusaurus/Translate';
import useDocusaurusContext from '@docusaurus/useDocusaurusContext';
import { useActivePlugin } from '@docusaurus/plugin-content-docs/client';
import DocBreadcrumbs from '@theme-original/DocBreadcrumbs';

import StatusChip from '@site/src/components/StatusChip';

/** The section header strip: package, the version it describes and its chip. */
function HeaderStrip() {
  const { pluginId } = useActivePlugin({ failfast: true });
  const { siteConfig } = useDocusaurusContext();
  const info = siteConfig.customFields.packages[pluginId];
  if (!info) return null;
  return (
    <div className="p3-strip">
      <strong>{info.name}</strong>
      {info.version && (
        <code className="p3-strip__version">
          <Translate id="puls3.strip.describes" values={{ version: info.version }}>
            {'Describes v{version}'}
          </Translate>
        </code>
      )}
      <StatusChip status={info.status} />
    </div>
  );
}

export default function DocBreadcrumbsWithStrip(props) {
  return (
    <>
      <HeaderStrip />
      <DocBreadcrumbs {...props} />
    </>
  );
}
