// Search dialog (D04) over the local Pagefind index written after the build.
import { useCallback, useEffect, useRef, useState } from 'react';
import Link from '@docusaurus/Link';
import { useHistory } from '@docusaurus/router';
import Translate, { translate } from '@docusaurus/Translate';

import Icon from '@site/src/components/Icon';
import { OPEN_SEARCH_EVENT } from '@site/src/components/openSearch';
import { groupBySection, pageUrl } from '@site/search.mjs';

const MAX_RESULTS = 12;

let index;
const loadIndex = () => {
  // The index only exists after the build, so the bundler must not resolve it.
  index ??= import(/* webpackIgnore: true */ '/pagefind/pagefind.js').catch((error) => {
    index = undefined;
    throw error;
  });
  return index;
};

export default function SearchBar() {
  const dialog = useRef(null);
  const history = useHistory();
  const [query, setQuery] = useState('');
  const [state, setState] = useState({ status: 'empty', results: [] });
  const [active, setActive] = useState(0);

  const open = useCallback(() => {
    if (!dialog.current.open) dialog.current.showModal();
  }, []);
  const close = () => dialog.current.close();

  useEffect(() => {
    const onKey = (event) => {
      if ((event.ctrlKey || event.metaKey) && event.key.toLowerCase() === 'k') {
        event.preventDefault();
        open();
      }
    };
    window.addEventListener('keydown', onKey);
    window.addEventListener(OPEN_SEARCH_EVENT, open);
    return () => {
      window.removeEventListener('keydown', onKey);
      window.removeEventListener(OPEN_SEARCH_EVENT, open);
    };
  }, [open]);

  useEffect(() => {
    setActive(0);
    if (!query.trim()) {
      setState({ status: 'empty', results: [] });
      return undefined;
    }
    let current = true;
    loadIndex()
      .then(async (pagefind) => {
        const found = await pagefind.search(query);
        const results = await Promise.all(found.results.slice(0, MAX_RESULTS).map((result) => result.data()));
        if (current) setState({ status: 'done', results });
      })
      .catch(() => current && setState({ status: 'unavailable', results: [] }));
    return () => {
      current = false;
    };
  }, [query]);

  const groups = groupBySection(state.results);
  const ordered = groups.flatMap(([, items]) => items);

  const onKeyDown = (event) => {
    if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
      event.preventDefault();
      const step = event.key === 'ArrowDown' ? 1 : -1;
      setActive((value) => (value + step + ordered.length) % (ordered.length || 1));
    } else if (event.key === 'Enter' && ordered[active]) {
      event.preventDefault();
      close();
      history.push(pageUrl(ordered[active].url));
    }
  };

  const label = translate({ id: 'puls3.search', message: 'Search' });
  return (
    <>
      <button type="button" className="p3-search-button" aria-label={label} onClick={open}>
        <Icon name="search" />
        <span>{label}</span>
      </button>
      <dialog
        ref={dialog}
        className="p3-search"
        aria-label={label}
        onClick={(event) => event.target === dialog.current && close()}
      >
        <div className="p3-search__panel">
          <input
            type="search"
            autoFocus
            aria-label={label}
            placeholder={translate({ id: 'puls3.search.placeholder', message: 'Search the docs' })}
            value={query}
            onChange={(event) => setQuery(event.target.value)}
            onKeyDown={onKeyDown}
          />
          <div className="p3-search__results" aria-live="polite">
            {state.status === 'empty' && (
              <p className="p3-muted">
                <Translate id="puls3.search.empty">Type to search</Translate>
              </p>
            )}
            {state.status === 'unavailable' && (
              <p className="p3-muted">
                <Translate id="puls3.search.unavailable">
                  The search index is only available in the built site.
                </Translate>
              </p>
            )}
            {state.status === 'done' && ordered.length === 0 && (
              <p>
                <Translate id="puls3.search.none" values={{ query }}>
                  {'No results for {query}'}
                </Translate>{' '}
                <Link to="/" onClick={close}>
                  <Translate id="puls3.notfound.home">Back to home</Translate>
                </Link>
              </p>
            )}
            {groups.map(([section, items]) => (
              <section key={section}>
                <h2>{section}</h2>
                {items.map((item) => (
                  <Link
                    key={item.url}
                    className={`p3-result ${ordered[active] === item ? 'p3-result--active' : ''}`}
                    to={`pathname://${pageUrl(item.url)}`}
                    target="_self"
                  >
                    <strong>{item.meta.title}</strong>
                    {/* Pagefind escapes the page text and only adds <mark>. */}
                    <span className="p3-muted" dangerouslySetInnerHTML={{ __html: item.excerpt }} />
                  </Link>
                ))}
              </section>
            ))}
          </div>
          <p className="p3-search__hint p3-muted">
            <Translate id="puls3.search.hint">Enter to open, Esc to close</Translate>
          </p>
        </div>
      </dialog>
    </>
  );
}
