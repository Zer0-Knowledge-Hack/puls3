# Docs site (#492)

Docusaurus site in `docs-site/`. Branch `feat/492-docs-site`, stacked on `docs/498-docs-site-blueprint` (PR #503). Delivery: ask-on-risk. Test runner: `npm run build` and `npm test` in `docs-site/`.

## Specs

Quoted from issue #492.

- **S1** "A Docusaurus project in `docs-site/`, with one docs section for each of the SDK, the CLI and the MCP server, plus a guides section for Studio."
- **S2** "The site reads the current folders `docs/cli`, `docs/sdk`, `docs/mcp` and `docs/studio` through the docs plugin `path` option. Nothing moves [...]. Spike first: loading docs outside the site root has failed with Yarn workspaces (docusaurus issue 9938). If it fails here, fall back to a build script that copies the four folders into the site at build time."
- **S3** "The theme and layouts from `docs/blueprints/docs-site.md` (#498): the home page (D01), the doc page layout (D02), the reference layout (D03), search (D04) and the 404 page (D05); the brand tokens as Docusaurus CSS variables in dark (default) and light; the four self-hosted font families; callouts, code blocks, tabs and the copy button as designed. All color values live in one theme stylesheet and come from `docs/brand/tokens.json`; no Stellar yellow. No visual decision is made here that the blueprint does not contain."
- **S4** "Search that works without an external service (a local index built at build time), covering the four doc sets." Acceptance: "Search finds `catalog_list` in each locale and works offline from the built site."
- **S5** "English and Spanish from the start, using the Docusaurus i18n support: English is the source and stays in `docs/`; Spanish lives in `docs-site/i18n/es/`. A language switcher on every page, search built per locale, `hreflang` links and a sitemap per locale. The configuration is ready to add Portuguese later without moving files." Translations are #499 and #500.
- **S6** "A workflow that builds the site on every PR and deploys it from `main` to Cloudflare Pages, built the way the app is (`scripts/cloudflare-pages-build.sh`)."
- **S7** "A stable URL, `docs.puls3.org`, linked from the root README. The DNS record is created by whoever manages puls3.org; until it exists the site is served from its Cloudflare Pages hostname and the README link is added when the domain is live. The Developers page switches its documentation links from `blob/main` to the site."
- **S8** "Only these four doc sets are published. `docs/submission/`, `docs/security/`, `docs/operations/` and the other folders stay out of the site."
- **S9** "Two CI checks for translations: every English page has a counterpart in each configured locale, and the code blocks (commands, flags, tool names, samples) of each pair of pages are identical. A page whose English text changed after its translation is reported, not blocked."
- **S10** Acceptance: "`npm run build` in `docs-site/` passes with broken links treated as errors." "The fonts are served from the site; the pages make no request to Google Fonts." "`puls3_cli_ts` tests still pass (`reference_doc.test.ts`) and no existing link to `docs/cli`, `docs/sdk`, `docs/mcp` or `docs/studio` breaks." "No page contains a secret." Tests: "Add a check that fails when the theme stylesheet contains a color that is not in `tokens.json`, or `#FDDA24`."

## Tasks

- [x] T1 Spike and scaffold: four docs sections from `../docs/*`, build with `onBrokenLinks: 'throw'` (S1, S2, S8). Inline.
- [x] T2 Theme: token CSS variables, Prism themes, fonts, color check (S3, S10). Inline.
- [x] T3 Layouts: D01, D02, D03, D05 and swizzles (S3). Inline.
- [x] T4 Search (D04) and i18n en/es (S4, S5). Inline.
- [x] T5 Translation checks (S9). Inline.
- [x] T6 CI job and Cloudflare Pages build script (S6, S10). Inline.
- [ ] T7 Developers page and README links (S7). Inline. Blocked: neither the Pages project nor `docs.puls3.org` exists yet, and switching now would ship dead links.

## Notes

- `docs-site/i18n/pending.json` lists the pages whose Spanish text is not written yet (#499), so CI stays green until then. A page outside that list without a translation fails.
