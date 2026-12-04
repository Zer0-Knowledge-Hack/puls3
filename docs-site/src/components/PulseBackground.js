// Static pulse rings with one focal point, off the text block.
export default function PulseBackground() {
  return (
    <svg className="p3-pulse" viewBox="0 0 520 520" aria-hidden="true" focusable="false">
      <circle className="p3-pulse__core" cx="260" cy="260" r="30" />
      {[120, 190, 260].map((r) => (
        <circle key={r} className="p3-pulse__ring" cx="260" cy="260" r={r - 1} />
      ))}
    </svg>
  );
}
