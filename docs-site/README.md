# puls3 docs site

The Docusaurus site of the SDK, CLI, MCP and Studio docs. It reads the markdown in `docs/sdk`, `docs/cli`, `docs/mcp` and `docs/studio`; nothing is copied. The design is [`docs/blueprints/docs-site.md`](../docs/blueprints/docs-site.md).

The changelog pages are the exception in form, not in source: `plugins/package-changelog.mjs` appends each package's `CHANGELOG.md` to its page at build time. After you edit a `CHANGELOG.md`, run `npx docusaurus clear` before you preview it, because the page itself did not change.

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

## Generated references

`docs/sdk/reference.md`, `docs/cli/commands.md` and `docs/mcp/reference.md` are written from the code. After you change an export, a command, an option or a tool, run `npm ci && npm run build && npm run docs` in `puls3_sdk_ts`, `puls3_cli_ts` or `puls3_mcp_ts` and commit the page: CI fails when it is stale. They stay in English in every locale (`GENERATED_PAGES` in `sections.mjs`).

## Deploying

[`deploy-docs.yml`](../.github/workflows/deploy-docs.yml) builds with `bash scripts/docs-site-pages-build.sh` and uploads `docs-site/build` to the Cloudflare Pages project `puls3-docs` after CI passes on `main`. The first run creates the project. Run it by hand with `gh workflow run deploy-docs.yml --ref main`.

The site is served from [docs.puls3.org](https://docs.puls3.org), a custom domain of the `puls3-docs` project. The repository variable `PULS3_DOCS_URL` sets the address used in canonical links and the sitemap; without it, the build uses the project's `pages.dev` address. A variable change does not redeploy: after `gh variable set PULS3_DOCS_URL --body <origin>`, run `gh workflow run deploy-docs.yml --ref main`.
