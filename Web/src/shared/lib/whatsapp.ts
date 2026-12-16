/**
  * Builds a WhatsApp (wa.me) link with a ready message.
 *
  * wa.me opens the WhatsApp app on mobile and WhatsApp Web on desktop,
  * so one button works in both cases.
 */

/**
  * We convert the technician number to the international form wa.me wants: digits only, no + or 00.
  * Egyptian numbers start 01 (11 digits) -> 20 plus the number without the leading zero.
  * If the number is already international (starts with 20 or another code) we leave it as is.
 */
export function waNumber(raw: string): string {
  let digits = (raw || '').replace(/[^\d]/g, '')
  if (digits.startsWith('00')) digits = digits.slice(2)
  if (digits.startsWith('0')) return `20${digits.slice(1)}`
  return digits
}

/** The create-technician-account message: the login email and the temporary password. */
export function technicianMessage(t: { name: string; email: string; password: string; reset?: boolean }): string {
  const head = t.reset ? `أهلا ${t.name}، باسوردك على Zabbat اتغيّر.` : `أهلا ${t.name}، حسابك على Zabbat اتعمل.`
  return [
    head,
    `الدخول: ${t.email}`,
    `الباسورد: ${t.password}`,
    'غيّر الباسورد بعد أول دخول.',
  ].join('\n')
}

/** A full wa.me link. Returns null when the number is empty. */
export function waLink(phone: string, message: string): string | null {
  const n = waNumber(phone)
  if (!n) return null
  return `https://wa.me/${n}?text=${encodeURIComponent(message)}`
}
