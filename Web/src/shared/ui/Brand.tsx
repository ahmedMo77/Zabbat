/**
  * Zabbat identity in the admin dashboard: the mark plus the Arabic name only.
  * No Latin and no repeating the name on the same screen.
 */
export function Brand({ large = false }: { large?: boolean }) {
  return (
    <div className={`brand ${large ? 'large' : ''}`}>
      <span className="mark" aria-hidden>ظ</span>
      <div>
        <b>ظبّط</b>
      </div>
    </div>
  )
}
