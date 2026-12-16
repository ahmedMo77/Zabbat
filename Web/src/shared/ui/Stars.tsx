/** Star rating. value from 0 to 5. */
export function Stars({ value, size = 18 }: { value: number; size?: number }) {
  const full = Math.round(value)
  return (
    <span className="stars" style={{ fontSize: size }} role="img" aria-label={`${value} من 5 نجوم`} dir="ltr">
      {[1, 2, 3, 4, 5].map((i) => (
        <span key={i} className={i <= full ? 'on' : 'off'}>★</span>
      ))}
    </span>
  )
}
