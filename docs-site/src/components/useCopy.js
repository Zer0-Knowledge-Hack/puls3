import { useCallback, useEffect, useRef, useState } from 'react';
import copyTextToClipboard from 'copy-text-to-clipboard';

import copyText from './copyText.mjs';

/** Copies `text` and keeps the "copied" feedback of the app for 2 s. */
export default function useCopy(text) {
  const [copied, setCopied] = useState(false);
  const timeout = useRef(undefined);
  const copy = useCallback(() => {
    copyText(text, globalThis.navigator?.clipboard, copyTextToClipboard)
      .then((ok) => {
        if (!ok) return;
        window.clearTimeout(timeout.current);
        setCopied(true);
        timeout.current = window.setTimeout(() => setCopied(false), 2000);
      })
      .catch(() => {});
  }, [text]);
  useEffect(() => () => window.clearTimeout(timeout.current), []);
  return [copied, copy];
}
