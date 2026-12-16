import { useState } from 'react'
import type { FormEvent } from 'react'
import { Navigate, useNavigate } from 'react-router-dom'
import { Brand } from '../../shared/ui/Brand'
import { useAuth } from './AuthContext'

export function LoginPage() {
  const { user, login, changePassword } = useAuth()
  const nav = useNavigate()
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState('')
  const [busy, setBusy] = useState(false)
  const [forced, setForced] = useState(false)
  const [next1, setNext1] = useState('')
  const [next2, setNext2] = useState('')
  const submit = async (e: FormEvent) => {
    e.preventDefault()
    setError('')
    setBusy(true)
    try {
      if (forced) {
        if (next1.length < 8) throw new Error('الباسورد الجديد لازم يكون 8 حروف على الأقل.')
        if (next1 !== next2) throw new Error('الباسوردين مش زي بعض.')
        if (next1 === password) throw new Error('اختار باسورد غير القديم.')
        await changePassword(email, password, next1)
        nav('/')
        return
      }
      const r = await login(email, password)
      if (r === 'mustChange') { setForced(true); return }
      nav('/')
    } catch (err) {
      setError((err as Error).message || 'بيانات الدخول غلط')
    } finally {
      setBusy(false)
    }
  }

  if (user && !forced) return <Navigate to="/" replace />

  if (forced) {
    return (
      <div className="login-wrap">
        <form className="panel login" onSubmit={submit}>
          <Brand large />
          <h2>غيّر الباسورد الأول</h2>
          <p className="muted">ده أول دخول بالباسورد المؤقت. اختار باسورد جديد عشان تكمّل للوحة الإدارة.</p>
          <label>الباسورد الجديد<input type="password" value={next1} onChange={(e) => setNext1(e.target.value)} autoFocus /></label>
          <label>اكتبه تاني<input type="password" value={next2} onChange={(e) => setNext2(e.target.value)} /></label>
          {error && <p className="err">{error}</p>}
          <button type="submit" disabled={busy}>{busy ? 'بيحفظ...' : 'حفظ والدخول'}</button>
        </form>
      </div>
    )
  }

  return (
    <div className="login-wrap">
      <form className="panel login" onSubmit={submit}>
        <Brand large />
        <p className="muted">ظبّطها مع Zabbat. سجّل دخولك للوحة الإدارة.</p>
        <label>الإيميل<input value={email} type="email" dir="ltr" onChange={(e) => setEmail(e.target.value)} autoFocus /></label>
        <label>الباسورد<input type="password" value={password} onChange={(e) => setPassword(e.target.value)} /></label>
        {error && <p className="err">{error}</p>}
        <button type="submit" disabled={busy}>{busy ? 'بيدخل...' : 'دخول'}</button>
      </form>
    </div>
  )
}
