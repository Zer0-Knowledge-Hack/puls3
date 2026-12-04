import Link from '@docusaurus/Link';
import Translate from '@docusaurus/Translate';

import PulseBackground from '@site/src/components/PulseBackground';
import { openSearch } from '@site/src/components/openSearch';

export default function NotFoundContent() {
  return (
    <main className="p3-notfound">
      <PulseBackground ring />
      <div className="container">
        <p className="p3-notfound__code">404</p>
        <h1>
          <Translate id="puls3.notfound.title">This page does not exist</Translate>
        </h1>
        <p className="p3-muted">
          <Translate id="puls3.notfound.body">The link may be old, or the page may have moved.</Translate>
        </p>
        <div className="p3-actions">
          <Link className="p3-button" to="/">
            <Translate id="puls3.notfound.home">Back to home</Translate>
          </Link>
          <button type="button" className="p3-button p3-button--outlined" onClick={openSearch}>
            <Translate id="puls3.notfound.search">Search the docs</Translate>
          </button>
        </div>
      </div>
    </main>
  );
}
