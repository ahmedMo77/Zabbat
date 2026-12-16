import { useState } from 'react'

interface Props {
  name: string
  password: string
  kind: 'customer' | 'technician'
  onClose: () => void
}

/**
 * Shows an admin-issued temporary password exactly once, with a copy button.
 * The plaintext never comes back from the API, so this panel is the only chance to read it.
 */
export function TempPassword({ name, password, kind, onClose }: Props) {
  const [copied, setCopied] = useState(false)
  const who = kind === 'technician' ? 'الفني' : 'العميل'
  return (
    <div className="panel secret">
      <h3>باسورد مؤقت لـ {name}</h3>
      <code>{password}</code>
      <p className="muted">
        الباسورد ده بيظهر مرة واحدة بس ومش بيتخزن عندنا. انسخه وابعته لـ{who} دلوقتي. {who} بيغيّره بعد أول دخول من «حسابي» في التطبيق.
      </p>
      <div className="row">
        <button onClick={() => { void navigator.clipboard?.writeText(password); setCopied(true) }}>{copied ? 'اتنسخ' : 'نسخ الباسورد'}</button>
        <button className="link" onClick={onClose}>إخفاء</button>
      </div>
    </div>
  )
}
