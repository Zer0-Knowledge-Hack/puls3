// Static pulse rings with one focal point, off the text block.
export default function PulseBackground({ ring = false }) {
  if (ring) {
    return (
      <svg className="p3-pulse p3-pulse--ring" viewBox="0 0 420 420" aria-hidden="true" focusable="false">
        <circle className="p3-pulse__ring" cx="210" cy="210" r="209" />
      </svg>
    );
  }
  return (
    <svg className="p3-pulse" viewBox="0 0 520 520" aria-hidden="true" focusable="false">
      <circle className="p3-pulse__core" cx="260" cy="260" r="30" />
      {[120, 190, 260].map((r) => (
        <circle key={r} className="p3-pulse__ring" cx="260" cy="260" r={r - 1} />
      ))}
    </svg>
  );
}
