/**
 * Writes `text` to the clipboard and says whether it worked. It never rejects:
 * the clipboard is missing in insecure contexts and can be denied.
 */
export default async function copyText(text, clipboard = globalThis.navigator?.clipboard) {
  try {
    await clipboard.writeText(text);
    return true;
  } catch {
    return false;
  }
}
