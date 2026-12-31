import { headTags } from './fonts.mjs';
import { readPackages } from './packages.mjs';
import githubAlerts from './plugins/github-alerts.mjs';
import packageChangelog from './plugins/package-changelog.mjs';
import referenceBlocks from './plugins/reference-blocks.mjs';
import repoLinks from './plugins/repo-links.mjs';
import { prismTheme } from './prism.mjs';
import {
  DEFAULT_LOCALE,
  LOCALES,
  REPOSITORY_URL,
  SECTION_PAGES,
  SECTIONS,
  sidebarItemsGenerator,
} from './sections.mjs';

const APP_URL = 'https://puls3.org/';

const docsSection = (id) => [
  '@docusaurus/plugin-content-docs',
  {
    id,
    path: `../docs/${id}`,
    routeBasePath: id,
    sidebarPath: './sidebars.js',
    sidebarItemsGenerator: sidebarItemsGenerator(id),
    beforeDefaultRemarkPlugins: [repoLinks, packageChangelog, githubAlerts],
    rehypePlugins: [referenceBlocks],
    editUrl: undefined,
  },
];

// The server build turns `import()` into `require()`, which drops `webpackIgnore`.
// The search index is written after the build and only the browser loads it.
const pagefindAtRuntime = () => ({
  name: 'pagefind-at-runtime',
  configureWebpack: (_config, isServer) =>
    isServer ? { externals: { '/pagefind/pagefind.js': 'commonjs /pagefind/pagefind.js' } } : {},
});

const firstPage = (id) => `/${id}/${SECTION_PAGES[id].pages[0]}`;

/** @type {import('@docusaurus/types').Config} */
export default {
  title: 'puls3 Docs',
  url: process.env.PULS3_DOCS_URL || 'https://docs.puls3.org',
  baseUrl: '/',
  trailingSlash: false,
  // Portuguese is added here later (issue 500); no file moves.
  i18n: {
    defaultLocale: DEFAULT_LOCALE,
    locales: LOCALES,
    localeConfigs: { en: { label: 'English' }, es: { label: 'Español' } },
  },
  favicon: 'favicon/favicon.svg',
  staticDirectories: ['static', '../assets/brand'],
  headTags,
  customFields: { packages: readPackages() },
  onBrokenLinks: 'throw',
  onBrokenAnchors: 'throw',
  markdown: {
    // The docs are plain markdown read on github.com too, so `.md` is not MDX.
    format: 'detect',
    // The generated references start with a comment, which hides their title from the sidebar.
    parseFrontMatter: async (params) => {
      const page = await params.defaultParseFrontMatter(params);
      return { ...page, content: page.content.replace(/^\s*<!--[\s\S]*?-->\s*/, '') };
    },
    hooks: { onBrokenMarkdownLinks: 'throw', onBrokenMarkdownImages: 'throw' },
  },
  presets: [['@docusaurus/preset-classic', { docs: false, blog: false, theme: { customCss: './src/css/theme.css' } }]],
  plugins: [...SECTIONS.map(docsSection), pagefindAtRuntime],
  themeConfig: {
    colorMode: { defaultMode: 'dark', respectPrefersColorScheme: false },
    navbar: {
      title: 'Docs',
      logo: {
        alt: 'puls3',
        src: 'logo/puls3-logo-light-small.svg',
        srcDark: 'logo/puls3-logo-dark-small.svg',
      },
      items: [
        ...SECTIONS.map((id) => ({
          to: firstPage(id),
          label: SECTION_PAGES[id].label,
          activeBaseRegex: `/${id}/`,
          position: 'right',
        })),
        { type: 'search', position: 'right' },
        { type: 'localeDropdown', position: 'right', className: 'p3-locale' },
        { href: REPOSITORY_URL, label: 'GitHub', position: 'right', className: 'p3-after-toggle' },
        { href: APP_URL, label: 'Open the app', position: 'right', className: 'p3-button p3-after-toggle' },
      ],
    },
    footer: {
      logo: {
        alt: 'puls3',
        src: 'logo/puls3-logo-light-small.svg',
        srcDark: 'logo/puls3-logo-dark-small.svg',
        height: 28,
      },
      links: [
        { label: 'Repository', href: REPOSITORY_URL },
        { label: 'App', href: APP_URL },
        { label: 'Brand', href: `${APP_URL}#/brand` },
        { label: 'License', href: `${REPOSITORY_URL}/blob/main/LICENSE` },
      ],
    },
    image: 'social/puls3-og-banner-1200x630.png',
    prism: { theme: prismTheme, darkTheme: prismTheme, additionalLanguages: ['bash', 'json', 'dart'] },
  },
};
