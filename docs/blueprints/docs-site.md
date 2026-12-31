# Docs site design

- **Issue:** #498 · **Date:** 2026-12-02
- **Sources:** [brand guide](../brand/README.md) and [`tokens.json`](../brand/tokens.json), [MVP screen specs](screens.md) (format and components), `puls3_flutter/lib/src/theme/puls3_theme.dart`, section 4 of CONTRIBUTING.md

How the Docusaurus docs site looks and behaves, so the site issue implements this blueprint without adding visual decisions of its own. It adds no new visual language: it applies the brand's "digital" rules (brand section 14) to a documentation layout. Same product, different job: the docs share the app's colors, type, radius and calm motion, and reuse the vocabulary of the Developers page (package cards, status chips, copyable code).

**Rules.** Dark is the default (brand section 9). The light theme exists because documentation is often read on paper-like backgrounds, and uses only the on-light tokens (brand section 10). Every color named here is a token of [`tokens.json`](../brand/tokens.json). Stellar yellow is never used and there is no Stellar monogram.

**Wireframes.** Every screen has a 1440 px and a 390 px wireframe in [`wireframes/`](wireframes/), named `<screen-id>-<width>.png`. D01 and D02 also exist in the light theme (`-light-`) and in Spanish (`-es-`), whose text is longer, to prove the layout holds; D02 also has the 390 px drawer. They are low to mid fidelity: layout, components, labels, type sizes and token colors are the design; icons are drawn as plain circles and the copy is representative. The Doto numerals in the wireframes use the Figma Doto weight 900 without the `ROND` axis (the Figma font has no axis control); the site uses `ROND` 100 (see [Fonts](#fonts-to-self-host)). Text that the wireframes show for something that may not exist yet (package names, versions, commands) is a placeholder; the site takes the real values from the package manifests.

**Figma:** [puls3 docs site wireframes (D01-D05)](https://www.figma.com/design/FRegfKaCbDwsR2LhoCaEMD). The exported PNGs in this repository are the source of truth, like the app's wireframes.

## Screens

| ID                                          | Route / kind                   | Wireframes                                                                                                                                                                                                                                                                                                                                       |
| ------------------------------------------- | ------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| [`D01-docs-home`](#d01-docs-home)           | `/`                            | [1440](wireframes/D01-docs-home-1440.png) · [390](wireframes/D01-docs-home-390.png) · light [1440](wireframes/D01-docs-home-light-1440.png) · [390](wireframes/D01-docs-home-light-390.png) · Spanish [1440](wireframes/D01-docs-home-es-1440.png) · [390](wireframes/D01-docs-home-es-390.png)                                                  |
| [`D02-doc-page`](#d02-doc-page)             | any guide                      | [1440](wireframes/D02-doc-page-1440.png) · [390](wireframes/D02-doc-page-390.png) · light [1440](wireframes/D02-doc-page-light-1440.png) · [390](wireframes/D02-doc-page-light-390.png) · Spanish [1440](wireframes/D02-doc-page-es-1440.png) · [390](wireframes/D02-doc-page-es-390.png) · drawer [390](wireframes/D02-doc-page-drawer-390.png) |
| [`D03-reference-page`](#d03-reference-page) | CLI, SDK and MCP references    | [1440](wireframes/D03-reference-page-1440.png) · [390](wireframes/D03-reference-page-390.png)                                                                                                                                                                                                                                                    |
| [`D04-search`](#d04-search)                 | Dialog opened from the top bar | [1440](wireframes/D04-search-1440.png) · [390](wireframes/D04-search-390.png)                                                                                                                                                                                                                                                                    |
| [`D05-not-found`](#d05-not-found)           | 404                            | [1440](wireframes/D05-not-found-1440.png) · [390](wireframes/D05-not-found-390.png)                                                                                                                                                                                                                                                              |

Every screen sits in the shell below: the top bar and the footer. The language switcher is in the top bar at every width and again in the drawer.

**Breakpoint.** The site has one, Docusaurus' own: **compact** is 996 px and below (the 390 px wireframes), **wide** is 997 px and above (the 1440 px wireframes). The site adds no other layout breakpoint.

**Top bar.** 56 px, `surface` background, a `hairline` divider below it, the C01-small lockup at 28 px (brand section 14). Left: logo and "Docs". Right: section links (SDK, CLI, MCP, Studio), search, language switcher (English and Spanish; Portuguese appears when it exists), theme toggle, GitHub, and the primary button "Open the app" (`ink` text on `accent`, 11.19:1; `white` text on `accentOnLight` in the light theme) that links to puls3.org. When compact, the bar keeps the menu button, the lockup, the language switcher, search and the theme toggle (each target 44 px); the section links and "Open the app" move into the drawer ([wireframe](wireframes/D02-doc-page-drawer-390.png)), which also holds the language switcher as a full-width row.

**Footer.** Links to the repo, the app, the brand page and the license, on `surface`. No Stellar logo unless the official one from the SDF brand kit is used unaltered (brand section 16).

---

### D01-docs-home

**Purpose:** introduce the three ways in (SDK, CLI, MCP) plus the Studio, and send each reader to the right first page. **Route:** `/`.

**Content, top to bottom:**

1. **Hero.** An Unbounded headline over a `PulseBackground` with one focal point in a corner, off the text block, 30 to 60% opacity, no fast motion, static under `prefers-reduced-motion`. One sentence below it and two buttons: "Start with the CLI" (primary) and "Read the catalog with the SDK" (outlined).
2. **Package cards.** Studio, SDK, CLI and MCP, in a row on wide screens and stacked on compact. Each card: Material icon in `accent` (like the Developers page), name, one line, the install or setup command in a copyable block, a status chip and the version. The version is shown in Doto 900 (a stat, allowed by brand section 11), never in small labels. Chips: "Beta 0.x" for the SDK and CLI, "Experimental 0.x" for the MCP server, "Deprecated" for the Dart SDK (a line under the cards). The Studio card uses "Beta 0.x" like the SDK and CLI; this is the one chip the design assumes rather than receives from the issue, and the site takes it from the app's release label.
3. **Start here.** Three paths: read the catalog, prepare a hire, connect an AI client.
4. **For coding agents.** A block that links `llms.txt`.
5. Footer.

| State           | What the user sees                                                                                              |
| --------------- | --------------------------------------------------------------------------------------------------------------- |
| Default         | All blocks above. Versions and chips come from the package manifests at build time.                             |
| Version unknown | The card shows its chip without the Doto numeral; the card keeps its height.                                    |
| Reduced motion  | The `PulseBackground` is static.                                                                                |
| Compact         | The four cards stack in one column; both hero buttons are full width.                                           |
| Light           | Same layout with the on-light tokens ([wireframe](wireframes/D01-docs-home-light-1440.png)).                    |
| Spanish         | Same layout; headline and card lines wrap to one more line ([wireframe](wireframes/D01-docs-home-es-1440.png)). |

**Components:** top bar, hero, package card, status chip, copyable command, path card, agents block, footer.

### D02-doc-page

**Purpose:** read a guide. **Route:** any guide page. The wireframe shows the MCP guide "Connect an AI client", which carries the tabs and the danger callout.

**Layout:** when wide, left sidebar 280 px, article with a reading width of up to about 760 px, right table of contents 240 px. When compact (996 px and below), the sidebar becomes the drawer and the table of contents collapses into a block at the top of the article. A **section header strip** on top of each package section shows the package name, the version it describes and its status chip (this is the version statement of the versioning issue).

**Content, top to bottom:** header strip, breadcrumbs, page title, intro, section heading, code block with tabs (for example Cursor and Claude Desktop), the "Important" callout, pager (previous and next).

| State                 | What the user sees                                                                                                                               |
| --------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| Default               | Sidebar with the active item marked in `lavender`, article, table of contents with the current heading marked.                                   |
| Compact               | No sidebar; "On this page" is a collapsed block above the title; pager cards stack.                                                              |
| Drawer open (compact) | A 300 px panel with logo, language switcher, section links, the section's items and "Open the app"; the page behind is dimmed with `ink` at 60%. |
| Code copied           | The copy button of the block shows the "copied" feedback of the app's `CommandSnippet` for 2 s.                                                  |
| Page not translated   | The page shows in English with a note callout, "This page is not translated yet."                                                                |
| Light / Spanish       | See the wireframes in the table above.                                                                                                           |

**Components:** sidebar, drawer, header strip, breadcrumbs, table of contents, tabs, code block, callout, pager.

### D03-reference-page

**Purpose:** look up a command, function or tool. **Route:** CLI, SDK and MCP references. Same layout as D02 with generated content: one **command, function or tool block** per item, with its name in JetBrains Mono (`accent`), a one-line description, an options table (option, type, description) and an example code block.

| State                | What the user sees                                                                           |
| -------------------- | -------------------------------------------------------------------------------------------- |
| Default              | The blocks in source order, each with a stable anchor; the table of contents lists them.     |
| Compact              | The options table drops the type column (the type moves into the description); blocks stack. |
| Item with no options | The table is omitted; the example stays.                                                     |

**Components:** everything in D02, plus command block and options table.

### D04-search

**Purpose:** find a page from anywhere. **Route:** a dialog opened from the top bar (button or `Ctrl K` / `Cmd K`).

| State       | What the user sees                                                                                                                             |
| ----------- | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| Empty query | The input with the focus ring in `accent` and the hint "Type to search".                                                                       |
| Results     | Result rows grouped by section (MCP, CLI, SDK); the first row is highlighted with a `lavender` border; key hint "Enter to open, Esc to close". |
| No results  | "No results for <query>" with a link to the home page.                                                                                         |
| Compact     | The dialog is full width minus 16 px margins and sits at the top.                                                                              |

The page behind is dimmed with `ink` at 60%. Focus returns to the search button on close.

**Components:** search dialog, search input, result row.

### D05-not-found

**Purpose:** recover from a bad link. **Route:** 404. A "404" in Unbounded 700, a short message ("This page does not exist"), one sentence, and two buttons: "Back to home" (primary) and "Search the docs" (outlined). A static `PulseBackground` ring sits off the text block.

| State   | What the user sees                     |
| ------- | -------------------------------------- |
| Default | As above; "Search the docs" opens D04. |
| Compact | Buttons stack at full width.           |

**Components:** top bar, message block, buttons, footer.

---

## Amendments after the audit

Decided in the [audit of the site](docs-site-audit.md) on 2026-12-31 (#504). Where an amendment and a wireframe differ, the amendment applies.

| #   | Screens  | The site does                                                                                     | Instead of                                        | Why                                                                                                     |
| --- | -------- | ------------------------------------------------------------------------------------------------- | ------------------------------------------------- | ------------------------------------------------------------------------------------------------------- |
| A1  | D02, D03 | The sidebar lists the pages of the current section only                                           | Every section in one sidebar                      | Each package is its own docs section, and the top bar already links the four                            |
| A2  | D02      | One heading per client, with its own code block                                                   | Tabs inside a code block                          | The guides are plain markdown that is also read on GitHub, which has no tabs. The tab styles stay ready |
| A3  | D02, D03 | The table of contents has no "On this page" title when wide                                       | A title above it                                  | Docusaurus' own component. When compact, the collapsed block does have the title                        |
| A4  | D02, D03 | Breadcrumbs start with a home icon and use chevrons                                               | Text and slashes                                  | Docusaurus' own component, with the same size and color                                                 |
| A5  | all      | "Docs" in `accent` with no divider, and the language and theme controls are icons with no border  | "Docs" in `text`, a divider and outlined controls | The contrast table already names the "Docs" label in `accent`                                           |
| A6  | all      | Footer links in `text`, with an icon when they leave the site                                     | Links in `muted`, no icon                         | More contrast, and the reader knows that the link leaves the docs                                       |
| A7  | D01      | The Studio card has no version                                                                    | "0.x" on every card                               | The Studio has no package manifest. It is the "Version unknown" state                                   |
| A8  | D01      | The copy control is the icon of the app's `CommandSnippet`                                        | The word "Copy"                                   | The element mapping already asks for that icon                                                          |
| A9  | D02, D03 | The header strip shows the npm name of the package, and its chip wraps to a second line at 390 px | A short name on one line                          | The npm name is what the reader installs                                                                |
| A10 | D04      | Results are grouped under a section title, with an excerpt that marks the words                   | One line per result, with the section on the left | The states table already asks for groups. The excerpt tells apart results of the same page              |
| A11 | D01, D05 | The `PulseBackground` sits closer to the corner. At 390 px its lines pass behind the text         | A focal point fully in view                       | At 35% opacity the text over it keeps its contrast                                                      |
| A12 | D03      | The options table has cell borders, and example blocks have no language label                     | An outer border only, and a "bash" title bar      | Same table style as the rest of the docs. The title bar is optional in the element mapping              |

---

## Component inventory

| Component                    | Screens                       | Docusaurus element              | Notes                                                                             |
| ---------------------------- | ----------------------------- | ------------------------------- | --------------------------------------------------------------------------------- |
| Top bar                      | all                           | Navbar                          | 56 px, `surface`, lockup 28 px, language switcher, theme toggle                   |
| Drawer                       | D02 (every page when compact) | Mobile sidebar                  | 300 px, holds the language switcher                                               |
| Footer                       | all                           | Footer                          | `surface`, four links                                                             |
| Hero and `PulseBackground`   | D01, D05                      | Homepage hero (custom)          | one focal point, static under reduced motion                                      |
| Package card                 | D01                           | Homepage feature card (custom)  | icon, name, line, command, chip, Doto version                                     |
| Status chip                  | D01, D02, D03                 | Custom MDX component            | outlined pill: Beta (`success`), Experimental (`lavender`), Deprecated (`accent`) |
| Copyable command             | D01                           | Code block, single line         | 44 px copy target                                                                 |
| Sidebar                      | D02, D03                      | Doc sidebar                     | 280 px, active marker `lavender`                                                  |
| Header strip                 | D02, D03                      | Swizzled `DocItem` header       | package, version, chip                                                            |
| Table of contents            | D02, D03                      | Table of contents               | 240 px, current heading marked                                                    |
| Tabs                         | D02                           | Tabs                            | outlined active tab in `accent`                                                   |
| Code block                   | D02, D03                      | Code block                      | `surface`, `hairline` border, 12 px radius                                        |
| Callout                      | D02                           | Admonitions                     | note, tip, warning, "Important"                                                   |
| Pager                        | D02, D03                      | Doc pagination                  | two outlined cards                                                                |
| Breadcrumbs                  | D02, D03                      | Breadcrumbs                     | muted, 13 px                                                                      |
| Command block, options table | D03                           | Generated reference (custom)    | name in `accent`                                                                  |
| Search dialog                | D04                           | Search (local or Algolia theme) | focus ring `accent`                                                               |

## Docusaurus element mapping

| Docusaurus element                      | Design element     | Specification                                                                                                                                                                                                                                                                                |
| --------------------------------------- | ------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Navbar (`navbar`)                       | Top bar            | 56 px, `surface`; links, search, locale dropdown, color-mode toggle, GitHub, "Open the app" button; hamburger and drawer when compact. Docusaurus hides the color-mode toggle and moves the locale dropdown into the drawer when compact, so the site overrides that to keep both in the bar |
| Doc sidebar (`theme-doc-sidebar`)       | Sidebar            | 280 px, `surface`; group labels Manrope 700 13 px `muted`; items Manrope 14 px; active item bold `text` with a 3 px `lavender` marker                                                                                                                                                        |
| Table of contents (`table-of-contents`) | Table of contents  | 240 px when wide; Manrope 13 px `muted`; current heading `text` with a 2 px `lavender` marker; collapses when compact                                                                                                                                                                        |
| Admonitions (`admonition`)              | Callouts           | note = `lavender`, tip = `success`, warning = `accent`, danger = `accent` with a filled `surface` and the label "Important"                                                                                                                                                                  |
| Code blocks (`prism-code`)              | Code block         | `surface`, 1 px `hairline`, 12 px radius, JetBrains Mono 13 px, 44 px copy button with the app's `CommandSnippet` icon and "copied" feedback, optional title bar                                                                                                                             |
| Tabs (`tabs`)                           | Tabs               | `hairline` borders, outlined active tab in `accent`, no shadow                                                                                                                                                                                                                               |
| Footer (`footer`)                       | Footer             | `surface`; repo, app, brand page, license; no Stellar logo                                                                                                                                                                                                                                   |
| Pagination (`pagination-nav`)           | Pager              | two outlined cards, label `muted`, title `accent`                                                                                                                                                                                                                                            |
| Breadcrumbs (`breadcrumbs`)             | Breadcrumbs        | Manrope 13 px `muted`                                                                                                                                                                                                                                                                        |
| Search                                  | Search dialog      | D04; input border `muted`, focus ring `accent`                                                                                                                                                                                                                                               |
| Blockquote, tables                      | Blockquote, tables | `hairline` borders, no shadow, no gradient                                                                                                                                                                                                                                                   |

## Type

All sizes in px. The scale follows `typography.scale` in the tokens, with the docs-specific steps below.

| Role                                                | Family and weight    | Size              |
| --------------------------------------------------- | -------------------- | ----------------- |
| Page title                                          | Unbounded 700        | 36 (28 at 390 px) |
| Section heading (h2)                                | Unbounded 500        | 24 (20 at 390 px) |
| Sub-heading (h3)                                    | Manrope 700          | 16                |
| Body                                                | Manrope 400          | 16                |
| Captions, secondary sidebar text, table of contents | Manrope              | 13                |
| Code, inline code, commands, tool names, addresses  | JetBrains Mono 400   | 13                |
| D01 hero headline                                   | Unbounded 700        | 56 (30 at 390 px) |
| Version numeral on a package card                   | Doto 900, `ROND` 100 | 40 (32 at 390 px) |

**Where Doto is used:** only for big numbers, which here means the version on the D01 package cards (a stat, brand section 11). **Where it is not:** body text, headings, small labels, chips, the D05 "404" (set in Unbounded), the logo, code.

## Color mapping

Dark theme (default); the light theme uses the on-light token in the third column.

| Role                                                                        | Dark token             | Light token                                                                                                      |
| --------------------------------------------------------------------------- | ---------------------- | ---------------------------------------------------------------------------------------------------------------- |
| Page background                                                             | `background`           | `paper`                                                                                                          |
| Sidebar, top bar, footer, cards, code blocks                                | `surface`              | `white`                                                                                                          |
| Body text                                                                   | `text`                 | `ink`                                                                                                            |
| Secondary text                                                              | `muted`                | `mutedOnLight`                                                                                                   |
| Links and primary actions                                                   | `accent`               | `accentOnLight`                                                                                                  |
| Primary button                                                              | `ink` text on `accent` | `white` text on `accentOnLight`                                                                                  |
| Secondary accents, active sidebar marker, "Experimental" chip, note callout | `lavender`             | `lavenderOnLight`                                                                                                |
| Success, "tip", "Beta" chip                                                 | `success`              | none yet (see [Contrast](#contrast-check)): `ink` text and a `mutedOnLight` marker until `successOnLight` exists |
| Borders and dividers (decorative)                                           | `hairline`             | `hairlineLight`                                                                                                  |
| Input borders, icon-button outlines                                         | `muted`                | `mutedOnLight`                                                                                                   |
| Focus ring                                                                  | `accent`               | `accentOnLight`                                                                                                  |
| Scrim behind drawer and dialog                                              | `ink` at 60%           | `ink` at 60%                                                                                                     |

**Callouts.** Note = lavender, tip = success, warning = accent. There is no error color in the brand; "danger" uses the accent with a filled `surface` and the label "Important". The MCP rule "this server cannot sign, fund or submit" uses the danger callout.

**Code blocks.** Syntax colors come only from tokens: keywords `lavender`, strings `success`, numbers and constants `accent`, comments `muted` (dark). Light, until `successOnLight` exists: keywords `lavenderOnLight`, strings `accentOnLight`, numbers and constants `ink`, comments `mutedOnLight`. Every pair reaches 4.5:1 on its surface (see the table below).

**Everything else.** Tabs, tables, blockquotes, pager, breadcrumbs and the search dialog use `hairline` borders, no shadows, no gradients and the focus ring above. Icons are Material icons, as in the app, until the custom 48-unit set exists (brand section 13). Motion is only calm transitions (150 ms ease, color and opacity), none under `prefers-reduced-motion`. Social: the existing OG banner (`assets/brand/social/puls3-og-banner-1200x630.png`) and the favicons from `assets/brand/favicon/`.

## Token mapping to Docusaurus

`docs/brand/tokens.json` to CSS variables. Dark goes under `[data-theme='dark']` (the default; set `colorMode.defaultMode: 'dark'` and `respectPrefersColorScheme: false`), light under `[data-theme='light']`. Docusaurus derives shade variables (`-dark`, `-darker`, `-darkest`, `-light`, `-lighter`, `-lightest`) from a primary; set every shade to the same token so no color outside the tokens appears, and show hover with an underline.

| Docusaurus variable                                                                                                                                           | Dark (token, value)                         | Light (token, value)             |
| ------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------- | -------------------------------- |
| `--ifm-background-color` (page)                                                                                                                               | `background` #0B0B0D                        | `paper` #F6F7F8                  |
| `--ifm-background-surface-color`, `--ifm-navbar-background-color`, `--ifm-footer-background-color`, `--ifm-card-background-color`, `--ifm-code-background`    | `surface` #16161A                           | `white` #FFFFFF                  |
| `--ifm-font-color-base`, `--ifm-heading-color`                                                                                                                | `text` #F6F7F8                              | `ink` #0B0B0D                    |
| `--ifm-font-color-secondary`, `--ifm-breadcrumb-color-active`                                                                                                 | `muted` #A3A3AD                             | `mutedOnLight` #5E5E6A           |
| `--ifm-color-primary` and its six shade variables, `--ifm-link-color`, `--ifm-menu-color-active`                                                              | `accent` #FFB547                            | `accentOnLight` #A05F00          |
| `--ifm-color-secondary-dark` (note admonition bar), `--ifm-color-info-dark` (info admonition, styled as note), `--docusaurus-toc-link-active-marker` (custom) | `lavender` #A99CF2                          | `lavenderOnLight` #6352CC        |
| `--ifm-color-success`, `--ifm-color-success-dark` (tip admonition bar)                                                                                        | `success` #2BD4A0                           | `mutedOnLight` #5E5E6A (interim) |
| `--ifm-color-warning`, `--ifm-color-danger` and their `-dark` shades (admonition bars)                                                                        | `accent` #FFB547                            | `accentOnLight` #A05F00          |
| `--ifm-color-{secondary,info,success,warning,danger}-contrast-background` (admonition fill)                                                                   | `surface` #16161A                           | `white` #FFFFFF                  |
| `--ifm-color-{secondary,info,success,warning,danger}-contrast-foreground` (admonition text)                                                                   | `text` #F6F7F8                              | `ink` #0B0B0D                    |
| `--ifm-toc-border-color`, `--ifm-table-border-color`, `--ifm-hr-background-color`, `--ifm-color-emphasis-200`, `--docusaurus-highlighted-code-line-bg`        | `hairline` #2A2A31                          | `hairlineLight` #D9DAE0          |
| `--ifm-color-emphasis-600` (input borders, icon outlines)                                                                                                     | `muted` #A3A3AD                             | `mutedOnLight` #5E5E6A           |
| `--ifm-global-radius`, `--ifm-button-border-radius`, `--ifm-pre-border-radius`, `--ifm-alert-border-radius`                                                   | `radius.md` 12                              | 12                               |
| `--ifm-code-border-radius`, input and chip radius                                                                                                             | `radius.sm` 8                               | 8                                |
| `--ifm-font-family-base`                                                                                                                                      | `"Manrope", system-ui, sans-serif`          | same                             |
| `--ifm-heading-font-family`                                                                                                                                   | `"Unbounded", "Manrope", sans-serif`        | same                             |
| `--ifm-font-family-monospace`                                                                                                                                 | `"JetBrains Mono", ui-monospace, monospace` | same                             |
| `--ifm-font-size-base`                                                                                                                                        | 16 px (`typography.scale.body`)             | same                             |
| `--ifm-h1-font-size`, `--ifm-h2-font-size`, `--ifm-h3-font-size`, `--ifm-code-font-size`                                                                      | 36 px, 24 px, 16 px, 13 px                  | same                             |
| `--ifm-spacing-horizontal`, `--ifm-spacing-vertical`, `--ifm-global-spacing`                                                                                  | `spacing` step 16                           | same                             |
| `--ifm-navbar-height`                                                                                                                                         | 56 px                                       | 56 px                            |
| `--doc-sidebar-width`                                                                                                                                         | 280 px                                      | 280 px                           |

Code blocks do not read `--ifm-code-background`, which only styles inline code. Their background and syntax colors come from the Prism themes (`themeConfig.prism.theme` and `darkTheme`): the site writes one per mode, with `surface` (dark) or `white` (light) as the plain background and the syntax tokens of [Color mapping](#color-mapping).

## Fonts to self-host

All four families are self-hosted from the site's own `static/fonts/`, with no request to Google Fonts. Every family is licensed under the SIL Open Font License 1.1; the license text and copyright line ship next to the font files.

| Family         | Use                             | File to ship                                                                     | Source                                                                                          | License and copyright line                                                                                |
| -------------- | ------------------------------- | -------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| Doto           | Version numerals                | `Doto[ROND,wght].ttf` (already in `assets/brand/fonts/`, with `OFL.txt`)         | [google/fonts `ofl/doto`](https://github.com/google/fonts/tree/main/ofl/doto)                   | OFL 1.1; "Copyright 2024 The Doto Project Authors (https://github.com/oliverlalan/Doto)"                  |
| Unbounded      | Page titles, headings, wordmark | `Unbounded[wght].ttf` (variable; weights 500 and 700 used)                       | [google/fonts `ofl/unbounded`](https://github.com/google/fonts/tree/main/ofl/unbounded)         | OFL 1.1; "Copyright 2022 The Unbounded Project Authors (https://github.com/googlefonts/unbounded)"        |
| Manrope        | Body and UI                     | `Manrope[wght].ttf` (variable; weights 400 to 700 used)                          | [google/fonts `ofl/manrope`](https://github.com/google/fonts/tree/main/ofl/manrope)             | OFL 1.1; "Copyright 2018 The Manrope Project Authors (https://github.com/googlefonts/manrope)"            |
| JetBrains Mono | Code                            | `JetBrainsMono[wght].ttf` (variable; weight 400; the italic file is not shipped) | [google/fonts `ofl/jetbrainsmono`](https://github.com/google/fonts/tree/main/ofl/jetbrainsmono) | OFL 1.1; "Copyright 2020 The JetBrains Mono Project Authors (https://github.com/JetBrains/JetBrainsMono)" |

The license name and copyright lines were read from the `OFL.txt` of each family in the google/fonts repository on 2026-12-02; the site ships that full `OFL.txt` next to each font file. Convert to `woff2` at build time, load with `font-display: swap`, and preload only Manrope 400 and Unbounded 700. Doto's `@font-face` and `font-variation-settings: "ROND" 100, "wght" 900` are in [`assets/brand/fonts/README.md`](../../assets/brand/fonts/README.md).

## Contrast check

Computed from `tokens.json` with the WCAG 2.x relative-luminance formula (sRGB channels linearized, ratio `(L1 + 0.05) / (L2 + 0.05)`) by a small script kept outside the repository; any pair can be recomputed with the same formula. Thresholds: 4.5:1 for text, 3:1 for graphics (icons, markers, input borders, focus rings). `hairline` and `hairlineLight` are decorative borders (the brand marks them so), so they are shown for information and the design never relies on them to identify a control: controls use `muted` / `mutedOnLight` outlines. The Doto numerals and headings are large text but are held to 4.5:1 anyway. The last two rows show `success` on white as a counter-example; they are not used.

| Theme | Foreground                | Background              | Use     | Where                                                         | Ratio | Min   | Result                    |
| ----- | ------------------------- | ----------------------- | ------- | ------------------------------------------------------------- | ----- | ----- | ------------------------- |
| Dark  | `text` #F6F7F8            | `background` #0B0B0D    | text    | Body text                                                     | 18.33 | 4.5:1 | Pass                      |
| Dark  | `text` #F6F7F8            | `surface` #16161A       | text    | Text in sidebar, cards, code                                  | 16.82 | 4.5:1 | Pass                      |
| Dark  | `muted` #A3A3AD           | `background` #0B0B0D    | text    | Secondary text, TOC, captions                                 | 7.87  | 4.5:1 | Pass                      |
| Dark  | `muted` #A3A3AD           | `surface` #16161A       | text    | Sidebar secondary text, code comments                         | 7.22  | 4.5:1 | Pass                      |
| Dark  | `accent` #FFB547          | `background` #0B0B0D    | text    | Links, "Docs" label                                           | 11.19 | 4.5:1 | Pass                      |
| Dark  | `accent` #FFB547          | `surface` #16161A       | text    | Links in cards, danger label, numbers/constants, Doto version | 10.27 | 4.5:1 | Pass                      |
| Dark  | `lavender` #A99CF2        | `background` #0B0B0D    | text    | Note label, secondary accent text                             | 8.17  | 4.5:1 | Pass                      |
| Dark  | `lavender` #A99CF2        | `surface` #16161A       | text    | Keywords, note label in callout                               | 7.50  | 4.5:1 | Pass                      |
| Dark  | `success` #2BD4A0         | `background` #0B0B0D    | text    | Tip label, success chip text                                  | 10.33 | 4.5:1 | Pass                      |
| Dark  | `success` #2BD4A0         | `surface` #16161A       | text    | Strings, tip label in callout                                 | 9.48  | 4.5:1 | Pass                      |
| Dark  | `ink` #0B0B0D             | `accent` #FFB547        | text    | Primary button "Open the app"                                 | 11.19 | 4.5:1 | Pass                      |
| Dark  | `accent` #FFB547          | `background` #0B0B0D    | graphic | Focus ring, card icon, danger callout bar                     | 11.19 | 3:1   | Pass                      |
| Dark  | `accent` #FFB547          | `surface` #16161A       | graphic | Card icon, danger callout bar                                 | 10.27 | 3:1   | Pass                      |
| Dark  | `lavender` #A99CF2        | `surface` #16161A       | graphic | Active sidebar marker, note callout bar                       | 7.50  | 3:1   | Pass                      |
| Dark  | `success` #2BD4A0         | `surface` #16161A       | graphic | Tip callout bar, success chip dot                             | 9.48  | 3:1   | Pass                      |
| Dark  | `muted` #A3A3AD           | `background` #0B0B0D    | graphic | Search input border, icon buttons                             | 7.87  | 3:1   | Pass                      |
| Dark  | `muted` #A3A3AD           | `surface` #16161A       | graphic | Code block copy icon, input border on surface                 | 7.22  | 3:1   | Pass                      |
| Dark  | `hairline` #2A2A31        | `background` #0B0B0D    | graphic | Borders, dividers (decorative, not required)                  | 1.38  | 3:1   | Info only (decorative)    |
| Dark  | `hairline` #2A2A31        | `surface` #16161A       | graphic | Card borders (decorative, not required)                       | 1.27  | 3:1   | Info only (decorative)    |
| Light | `ink` #0B0B0D             | `paper` #F6F7F8         | text    | Body text                                                     | 18.33 | 4.5:1 | Pass                      |
| Light | `ink` #0B0B0D             | `white` #FFFFFF         | text    | Text in sidebar, cards, code                                  | 19.66 | 4.5:1 | Pass                      |
| Light | `mutedOnLight` #5E5E6A    | `paper` #F6F7F8         | text    | Secondary text, TOC, captions                                 | 5.96  | 4.5:1 | Pass                      |
| Light | `mutedOnLight` #5E5E6A    | `white` #FFFFFF         | text    | Sidebar secondary text, code comments                         | 6.39  | 4.5:1 | Pass                      |
| Light | `accentOnLight` #A05F00   | `paper` #F6F7F8         | text    | Links                                                         | 4.74  | 4.5:1 | Pass                      |
| Light | `accentOnLight` #A05F00   | `white` #FFFFFF         | text    | Links in cards, danger label, numbers                         | 5.08  | 4.5:1 | Pass                      |
| Light | `lavenderOnLight` #6352CC | `paper` #F6F7F8         | text    | Note label                                                    | 5.42  | 4.5:1 | Pass                      |
| Light | `lavenderOnLight` #6352CC | `white` #FFFFFF         | text    | Keywords, note label in callout                               | 5.82  | 4.5:1 | Pass                      |
| Light | `white` #FFFFFF           | `accentOnLight` #A05F00 | text    | Primary button "Open the app"                                 | 5.08  | 4.5:1 | Pass                      |
| Light | `accentOnLight` #A05F00   | `paper` #F6F7F8         | graphic | Focus ring, danger callout bar                                | 4.74  | 3:1   | Pass                      |
| Light | `accentOnLight` #A05F00   | `white` #FFFFFF         | graphic | Card icon, callout bar                                        | 5.08  | 3:1   | Pass                      |
| Light | `lavenderOnLight` #6352CC | `white` #FFFFFF         | graphic | Active sidebar marker, note callout bar                       | 5.82  | 3:1   | Pass                      |
| Light | `mutedOnLight` #5E5E6A    | `paper` #F6F7F8         | graphic | Search input border, icon buttons                             | 5.96  | 3:1   | Pass                      |
| Light | `mutedOnLight` #5E5E6A    | `white` #FFFFFF         | graphic | Copy icon, input border on cards                              | 6.39  | 3:1   | Pass                      |
| Light | `hairlineLight` #D9DAE0   | `paper` #F6F7F8         | graphic | Borders, dividers (decorative, not required)                  | 1.30  | 3:1   | Info only (decorative)    |
| Light | `hairlineLight` #D9DAE0   | `white` #FFFFFF         | graphic | Card borders (decorative, not required)                       | 1.39  | 3:1   | Info only (decorative)    |
| Light | `success` #2BD4A0         | `white` #FFFFFF         | text    | Tip / strings if success were used on light                   | 1.90  | 4.5:1 | Below threshold, not used |
| Light | `success` #2BD4A0         | `white` #FFFFFF         | graphic | Tip bar if success were used on light                         | 1.90  | 3:1   | Below threshold, not used |

**Result.** Every pair the design uses is at or above its threshold in both themes, and the ratios agree with `contrast.pairs` in `tokens.json`. Two points are called out rather than hidden:

1. **`success` on white (1.90:1, text and graphic) fails.** The brand has no on-light success token, so the light theme cannot use `success` for the "tip" callout, "Beta" chips or string literals. This blueprint uses the interim mapping above (`ink` text, `mutedOnLight` markers, strings in `accentOnLight`), all of which pass. **Token-only fix:** add `successOnLight` to `docs/brand/tokens.json`. `#0A7A5A` passes on both light surfaces (4.96:1 on `paper`, 5.32:1 on `white`). This is a proposal, not a token yet, and needs a brand decision; then the three interim mappings switch to it.
2. **Hairlines (1.27:1 to 1.39:1)** are below 3:1, which is acceptable for decorative borders. If the site later needs a border to identify a control on its own, use `muted` / `mutedOnLight` (7.22:1 on `surface`, 6.39:1 on `white`).
