// The four self-hosted families (docs/blueprints/docs-site.md, "Fonts to
// self-host"). Sources are relative to docs-site/.
export const FONTS = [
  {
    family: 'Manrope',
    source: '.fonts/manrope/Manrope[wght].ttf',
    url: '/fonts/manrope/manrope.woff2',
    weight: '400 700',
    preload: true,
  },
  {
    family: 'Unbounded',
    source: '.fonts/unbounded/Unbounded[wght].ttf',
    url: '/fonts/unbounded/unbounded.woff2',
    weight: '500 700',
    preload: true,
  },
  {
    family: 'JetBrains Mono',
    source: '.fonts/jetbrainsmono/JetBrainsMono[wght].ttf',
    url: '/fonts/jetbrainsmono/jetbrainsmono.woff2',
    weight: '400',
  },
  {
    family: 'Doto ROND',
    source: '../assets/brand/fonts/Doto[ROND,wght].ttf',
    url: '/fonts/doto/doto.woff2',
    weight: '100 900',
  },
];

const face = ({ family, url, weight }) =>
  `@font-face{font-family:'${family}';src:url('${url}') format('woff2');font-weight:${weight};font-display:swap}`;

export const headTags = [
  { tagName: 'style', attributes: {}, innerHTML: FONTS.map(face).join('') },
  ...FONTS.filter((font) => font.preload).map(({ url }) => ({
    tagName: 'link',
    attributes: { rel: 'preload', href: url, as: 'font', type: 'font/woff2', crossorigin: 'anonymous' },
  })),
];
