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

[`deploy-docs.yml`](../.github/workflows/deploy-docs.yml) builds with `bash scripts/docs-site-pages-build.sh` and uploads `docs-site/build` to the Cloudflare Pages project `puls3-docs` after CI passes on `main`. The first run creates the project. Run it by hand with `gh workflow run deploy-docs.yml --ref main`.

The site is built for its `pages.dev` address. To serve it from `docs.puls3.org`, add that custom domain to the `puls3-docs` project, create the DNS record, and then set the repository variable with `gh variable set PULS3_DOCS_URL --body https://docs.puls3.org` and run `gh workflow run deploy-docs.yml --ref main`, because a variable change does not redeploy.
