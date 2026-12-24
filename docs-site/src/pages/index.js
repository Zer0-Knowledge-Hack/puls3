import Link from '@docusaurus/Link';
import Translate, { translate } from '@docusaurus/Translate';
import useDocusaurusContext from '@docusaurus/useDocusaurusContext';
import Layout from '@theme/Layout';

import CopyControl from '@site/src/components/CopyControl';
import Icon from '@site/src/components/Icon';
import PulseBackground from '@site/src/components/PulseBackground';
import StatusChip from '@site/src/components/StatusChip';

const CARDS = [
  {
    id: 'studio',
    title: 'Studio',
    icon: 'web',
    to: '/studio/builder-guide',
    line: () => translate({ id: 'puls3.card.studio', message: 'Build and deploy agents in the browser.' }),
  },
  {
    id: 'sdk',
    title: 'SDK',
    icon: 'code',
    to: '/sdk/quickstart',
    line: () => translate({ id: 'puls3.card.sdk', message: 'Read the catalog and prepare hires from your own code.' }),
  },
  {
    id: 'cli',
    title: 'CLI',
    icon: 'terminal',
    to: '/cli/quickstart',
    line: () => translate({ id: 'puls3.card.cli', message: 'Browse agents and deploy your own from the terminal.' }),
  },
  {
    id: 'mcp',
    title: 'MCP',
    icon: 'hub',
    to: '/mcp/setup',
    line: () => translate({ id: 'puls3.card.mcp', message: 'Let an AI client read the catalog and prepare hires.' }),
  },
];

const PATHS = [
  {
    to: '/sdk/quickstart',
    title: () => translate({ id: 'puls3.path.catalog', message: 'Read the catalog' }),
    line: () => translate({ id: 'puls3.path.catalog.line', message: 'List agents and read their details.' }),
  },
  {
    to: '/sdk/sessions',
    title: () => translate({ id: 'puls3.path.hire', message: 'Prepare a hire' }),
    line: () => translate({ id: 'puls3.path.hire.line', message: 'Sign in with a wallet session and start a hire.' }),
  },
  {
    to: '/mcp/setup',
    title: () => translate({ id: 'puls3.path.client', message: 'Connect an AI client' }),
    line: () => translate({ id: 'puls3.path.client.line', message: 'Add the MCP server to Cursor or Claude Desktop.' }),
  },
];

function PackageCard({ card, info }) {
  return (
    <article className="p3-card">
      <header className="p3-card__header">
        <Icon name={card.icon} size={24} />
        <h2>
          <Link to={card.to}>{card.title}</Link>
        </h2>
        {info.version && <span className="p3-card__version">{info.version}</span>}
      </header>
      <p className="p3-muted">{card.line()}</p>
      <div className="p3-command">
        <code>{info.command.replace(/^https:\/\//, '')}</code>
        <CopyControl text={info.command} />
      </div>
      <StatusChip status={info.status} />
    </article>
  );
}

export default function Home() {
  const { siteConfig } = useDocusaurusContext();
  const { packages } = siteConfig.customFields;
  return (
    <Layout title={translate({ id: 'puls3.home.title', message: 'Documentation' })}>
      <main className="p3-home">
        <section className="p3-hero">
          <PulseBackground />
          <div className="container">
            <h1>
              <Translate id="puls3.hero.headline">Documentation for the puls3 agent marketplace</Translate>
            </h1>
            <p className="p3-muted">
              <Translate id="puls3.hero.line">
                Read the catalog, prepare a hire and connect an AI client with the SDK, the CLI or the MCP server.
              </Translate>
            </p>
            <div className="p3-actions">
              <Link className="p3-button" to="/cli/quickstart">
                <Translate id="puls3.hero.cli">Start with the CLI</Translate>
              </Link>
              <Link className="p3-button p3-button--outlined" to="/sdk/quickstart">
                <Translate id="puls3.hero.sdk">Read the catalog with the SDK</Translate>
              </Link>
            </div>
          </div>
        </section>

        <section className="container p3-section">
          <div className="p3-cards">
            {CARDS.map((card) => (
              <PackageCard key={card.id} card={card} info={packages[card.id]} />
            ))}
          </div>
          <p className="p3-deprecated p3-muted">
            <Translate id="puls3.dartSdk">Dart SDK</Translate> <StatusChip status="deprecated" />
          </p>
        </section>

        <section className="container p3-section">
          <h2>
            <Translate id="puls3.start">Start here</Translate>
          </h2>
          <div className="p3-paths">
            {PATHS.map((path) => (
              <Link key={path.to} className="p3-card p3-path" to={path.to}>
                <strong>{path.title()}</strong>
                <span className="p3-muted">{path.line()}</span>
              </Link>
            ))}
          </div>
        </section>

        <section className="container p3-section">
          <div className="p3-card">
            <h2>
              <Translate id="puls3.agents">For coding agents</Translate>
            </h2>
            <p className="p3-muted">
              <Translate id="puls3.agents.line">
                Point your agent at llms.txt for a machine-readable index of these docs.
              </Translate>
            </p>
            <a href="/llms.txt">
              <code>llms.txt</code>
            </a>
          </div>
        </section>
      </main>
    </Layout>
  );
}
