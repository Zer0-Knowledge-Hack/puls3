// Pure helpers of the search dialog (D04).
export const pageUrl = (url) => url.replace(/(\/index)?\.html(?=$|#)/, '') || '/';

/** Groups results by doc section, keeping the order of the best match. */
export function groupBySection(results) {
  const groups = new Map();
  for (const result of results) {
    const section = result.meta?.section ?? '';
    if (!groups.has(section)) groups.set(section, []);
    groups.get(section).push(result);
  }
  return [...groups];
}
