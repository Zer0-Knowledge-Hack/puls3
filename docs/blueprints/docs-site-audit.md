# Docs site audit

- **Issue:** #504 · **Date:** 2026-12-31
- **Design:** [docs site design](docs-site.md) and its [wireframes](wireframes/)
- **Site:** <https://docs.puls3.org> at `895b8c65`

**Result:** the site follows the design. The audit found 22 differences: 9 are fixed in the site, 12 are amendments of the design and 1 stays as it is, with its reason (the unused colors of the [built stylesheet](#colors-and-fonts)).

## How it was checked

- Headless Chrome opened each page at 1440 px and 390 px, in dark and light, and each capture was compared with its wireframe.
- Sizes, fonts, weights and colors were read from the computed styles of the page, not by eye.
- After the fixes, eight pages were built locally and measured again in both themes and widths: the home page in English and Spanish, the MCP setup, two CLI pages, the SDK reference, the Studio guide and the 404 page.

## Screens

"F" is a fix and "A" is an [amendment](docs-site.md#amendments-after-the-audit).

| Screen             | Theme | 1440 px                           | 390 px                           |
| ------------------ | ----- | --------------------------------- | -------------------------------- |
| D01 home           | Dark  | F7, A5, A6, A7, A8, A11           | F7, A5, A6, A7, A8, A11          |
| D01 home           | Light | F7, A5, A6, A7, A8, A11           | F7, A5, A6, A7, A8, A11          |
| D01 home, Spanish  | Dark  | F7, A5, A6, A7, A8, A11           | F7, A5, A6, A7, A8, A11          |
| D01 home, Spanish  | Light | F7, A5, A6, A7, A8, A11           | F7, A5, A6, A7, A8, A11          |
| D02 guide          | Dark  | F1, F2, F4, F5, A1 to A6, A9      | F1, F2, F3, F5, A2, A4 to A6, A9 |
| D02 guide          | Light | F1, F2, F4, F5, A1 to A6, A9      | F1, F2, F3, F5, A2, A4 to A6, A9 |
| D02 guide, Spanish | Dark  | F1, F2, F4, F5, A1 to A6, A9      | F1, F2, F3, F5, A2, A4 to A6, A9 |
| D02 guide, Spanish | Light | F1, F2, F4, F5, A1 to A6, A9      | F1, F2, F3, F5, A2, A4 to A6, A9 |
| D02 drawer         | Both  | Not applicable                    | F4, A1, A5                       |
| D03 reference      | Dark  | F4, F5, F6, A1, A3 to A6, A9, A12 | F3, F5, F6, A4 to A6, A9, A12    |
| D03 reference      | Light | F4, F5, F6, A1, A3 to A6, A9, A12 | F3, F5, F6, A4 to A6, A9, A12    |
| D04 search         | Dark  | F9, A10                           | F9, A10                          |
| D04 search         | Light | F9, A10                           | F9, A10                          |
| D05 not found      | Dark  | A5, A6, A11                       | F8, A5, A6, A11                  |
| D05 not found      | Light | A5, A6, A11                       | F8, A5, A6, A11                  |

The Spanish and light wireframes exist only for D01 and D02. The other light rows were compared with the dark wireframe and the color mapping.

**States checked:** empty search, results, no results, open drawer, "Copied" for 2 seconds, version unknown, and focus back on the search button after Esc. "Page not translated" is in the code, but no page shows it today.

## Fixed in the site

| #   | Difference                                                                                                                             | Fix                                                                         |
| --- | -------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------- |
| F1  | Inline code inside the "Important" callout had a red background, and inline code had a black border at 10%. Neither is a token         | `background` and `hairline`                                                 |
| F2  | The callout label was in uppercase Unbounded, in `text`, with a flame icon                                                             | Manrope 700 13 px in the color of the callout, no icon                      |
| F3  | "On this page" had no border or surface when compact                                                                                   | `surface`, `hairline` border, 12 px radius                                  |
| F4  | The inactive sidebar items were semibold, and the generated references appeared as "reference" and "commands"                          | Weight 400, and the title of the page                                       |
| F5  | Breadcrumbs measured 12.8 px, and the copy icon of a code block was in `text`                                                          | 13 px and `muted`                                                           |
| F6  | In a reference, table headers were centered in `text`, the description was in `text`, and long options broke in two lines when compact | Headers to the left in `muted`, description in `muted`, options on one line |
| F7  | "Dart SDK" touched its "Deprecated" chip                                                                                               | 8 px between them                                                           |
| F8  | At 390 px the "404" kept its wide size, 104 px, and the message took two lines                                                         | 64 px, and 20 px for the message                                            |
| F9  | The browser's own clear button of the search input was blue                                                                            | Removed. Esc closes the dialog                                              |

## Element mapping

| Element           | Result                                                                                                                |
| ----------------- | --------------------------------------------------------------------------------------------------------------------- |
| Navbar            | Follows it: 56 px, `surface`, 28 px lockup. When compact it keeps language, search and theme, 44 px each. A5          |
| Sidebar           | Follows it: 280 px, group label 13 px in `muted`, items 14 px, active item bold with a 3 px `lavender` marker. F4, A1 |
| Table of contents | Follows it: 240 px, 13 px, 2 px `lavender` marker. F3, A3                                                             |
| Admonitions       | Follow it after F1 and F2. Only the "Important" one is in use                                                         |
| Code blocks       | Follow it: `surface`, 1 px `hairline`, 12 px radius, JetBrains Mono 13 px, 44 px copy button. F5                      |
| Tabs              | Styled as the design says, but no page uses them. A2                                                                  |
| Footer            | Follows it: `surface`, four links, no Stellar logo. A6                                                                |

## Colors and fonts

- **Site stylesheet:** every color of `docs-site/src/css/theme.css` is a token, and `#FDDA24` is not used. `test/theme-colors.test.mjs` checks both in CI.
- **Painted colors:** after F1, every text, background, border and icon color painted on the eight pages is a token, at full opacity except the `ink` scrim at 60%.
- **Built stylesheet:** the bundle also has 75 colors that are not tokens, the defaults of Infima, the CSS framework of Docusaurus. The theme overrides the ones that the site paints. **Decision:** they stay. Removing them needs a build step that rewrites the CSS of a dependency on every update, and the reader would see no change. What must be a token is every color that the site paints.
- **Type:** the measured sizes and weights are the ones of the [type table](docs-site.md#type). Doto appears only on the three versions of the home page.
- **Fonts:** the four families are served from `/fonts/` of the site. No page made a request to Google Fonts. The only other host was `static.cloudflareinsights.com`, the analytics script that Cloudflare adds to the published site.

## Contrast

Recomputed from the color variables of the built CSS. All the pairs of the [contrast check](docs-site.md#contrast-check) give the same ratios as in the design. The minimum is 4.5:1 for text and 3:1 for graphics.

| Token                         | Used for         | Dark, page | Dark, surface | Light, page | Light, surface |
| ----------------------------- | ---------------- | ---------- | ------------- | ----------- | -------------- |
| `text`, `ink`                 | Text             | 18.33      | 16.82         | 18.33       | 19.66          |
| `muted`, `mutedOnLight`       | Text and graphic | 7.87       | 7.22          | 5.96        | 6.39           |
| `accent`, `accentOnLight`     | Text and graphic | 11.19      | 10.27         | 4.74        | 5.08           |
| `lavender`, `lavenderOnLight` | Text and graphic | 8.17       | 7.50          | 5.42        | 5.82           |
| `success`                     | Text and graphic | 10.33      | 9.48          | Not used    | Not used       |
| Text of the main button       | Text             | 11.19      | 11.19         | 5.08        | 5.08           |
| `hairline`, `hairlineLight`   | Decorative only  | 1.38       | 1.27          | 1.30        | 1.39           |

The painted text was measured too, each one with the background behind it: the lowest ratio on the eight pages is 4.74:1.

## Left out

| Item                                  | Where it goes                                                                             |
| ------------------------------------- | ----------------------------------------------------------------------------------------- |
| Tabs in a guide                       | Nowhere: amendment A2                                                                     |
| Note, tip and warning callouts in use | Nothing to build: they are styled, and a page can use them                                |
| `successOnLight`                      | A brand decision, proposed in the [contrast check](docs-site.md#contrast-check). No issue |
| Portuguese                            | #500                                                                                      |
