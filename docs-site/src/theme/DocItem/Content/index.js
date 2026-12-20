import Translate from '@docusaurus/Translate';
import useDocusaurusContext from '@docusaurus/useDocusaurusContext';
import { useActivePlugin, useDoc } from '@docusaurus/plugin-content-docs/client';
import Admonition from '@theme/Admonition';
import DocItemContent from '@theme-original/DocItem/Content';

import { SECTION_PAGES } from '@site/sections.mjs';

/** Marks the doc body for the local search index and flags untranslated pages. */
export default function DocItemContentWrapper(props) {
  const { pluginId } = useActivePlugin({ failfast: true });
  const { metadata } = useDoc();
  const { i18n } = useDocusaurusContext();
  const untranslated = i18n.currentLocale !== i18n.defaultLocale && !metadata.source.startsWith('@site/i18n/');
  return (
    <div data-pagefind-body data-pagefind-meta={`section:${SECTION_PAGES[pluginId].label}`}>
      {untranslated && (
        <div data-pagefind-ignore>
          <Admonition type="note">
            <Translate id="puls3.untranslated">This page is not translated yet.</Translate>
          </Admonition>
        </div>
      )}
      <DocItemContent {...props} />
    </div>
  );
}
