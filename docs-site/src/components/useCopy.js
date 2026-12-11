import { useCallback, useEffect, useRef, useState } from 'react';

import copyText from './copyText.mjs';

/** Copies `text` and keeps the "copied" feedback of the app for 2 s. */
export default function useCopy(text) {
  const [copied, setCopied] = useState(false);
  const timeout = useRef(undefined);
  const copy = useCallback(() => {
    copyText(text).then((ok) => {
      if (!ok) return;
      window.clearTimeout(timeout.current);
      setCopied(true);
      timeout.current = window.setTimeout(() => setCopied(false), 2000);
    });
  }, [text]);
  useEffect(() => () => window.clearTimeout(timeout.current), []);
  return [copied, copy];
}
