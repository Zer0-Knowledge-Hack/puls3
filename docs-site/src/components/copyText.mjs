/**
 * Writes `text` to the clipboard using the Async Clipboard API when available,
 * falling back to `fallback` when `clipboard` is unavailable or fails.
 * Never rejects; returns whether copying succeeded.
 */
export default async function copyText(text, clipboard = globalThis.navigator?.clipboard, fallback) {
  if (typeof clipboard?.writeText === 'function') {
    try {
      await clipboard.writeText(text);
      return true;
    } catch {
      // Fall through to fallback when clipboard.writeText is denied or fails.
    }
  }
  if (typeof fallback === 'function') {
    try {
      return Boolean(fallback(text));
    } catch {
      return false;
    }
  }
  return false;
}
