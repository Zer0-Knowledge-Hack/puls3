# puls3 docs site

The Docusaurus site of the SDK, CLI, MCP and Studio docs. It reads the markdown in `docs/sdk`, `docs/cli`, `docs/mcp` and `docs/studio`; nothing is copied. The design is [`docs/blueprints/docs-site.md`](../docs/blueprints/docs-site.md).

The font files are not versioned: the build downloads them once from a pinned commit of google/fonts, checks their sha256 and converts them to woff2.

```bash
npm ci
npm test              # links, colors, search helpers, translation rules
npm run translations  # the translation checks
npm run build         # both locales and the local search index
npm run serve         # search only works on the built site
```

## Upgrading Docusaurus

`CodeBlock/Buttons/CopyButton` and `Navbar/MobileSidebar/Layout` use `@docusaurus/theme-common/internal`, which has no stability guarantee. The versions are pinned; check both when you bump them.

## Translations

English is the source and stays in `docs/`. A translated page lives in `i18n/<locale>/docusaurus-plugin-content-docs-<section>/current/<page>.md` with the same code blocks as the English page. When you add one, remove it from `i18n/pending.json` and run `npm run translations -- --record`.

## Deploying

The Cloudflare Pages project builds with `bash scripts/docs-site-pages-build.sh` (from the repository root) and publishes `docs-site/build`. Set `NODE_VERSION=22` and, until `docs.puls3.org` resolves, `PULS3_DOCS_URL` to the Pages hostname.
