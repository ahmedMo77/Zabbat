import { createContext, useContext, useEffect, useState } from 'react'
import type { ReactNode } from 'react'
import { api, getToken } from '../../shared/api/client'

interface AuthValue {
  user: string | null
  /** true = signed in, 'mustChange' = must change the password before anything else. */
  login: (email: string, password: string) => Promise<boolean | 'mustChange'>
  changePassword: (email: string, current: string, next: string) => Promise<void>
  logout: () => void
}

const Ctx = createContext<AuthValue | null>(null)
const KEY = 'zabbat_admin_user'

/** A real sign-in on /api/auth/login (Admin role only). */
export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<string | null>(() => (getToken() ? sessionStorage.getItem(KEY) : null))
  const login = async (email: string, password: string) => {
    const r = await api.login(email, password)
    if (r.role !== 'Admin') {
      api.logout()
      throw new Error('الحساب ده مش أدمن.')
    }
    if (r.mustChangePassword) return 'mustChange'
    sessionStorage.setItem(KEY, r.name || email.trim())
    setUser(r.name || email.trim())
    return true
  }
  const changePassword = async (email: string, current: string, next: string) => {
    await api.changePassword(current, next)
    api.logout()
    await login(email, next)
  }
  const logout = () => {
    api.logout()
    sessionStorage.removeItem(KEY)
    setUser(null)
  }

  // Any 401 from the API (expired or revoked token) signs the user out immediately.
  useEffect(() => {
    const onUnauthorized = () => {
      sessionStorage.removeItem(KEY)
      setUser(null)
    }
    window.addEventListener('zabbat:unauthorized', onUnauthorized)
    return () => window.removeEventListener('zabbat:unauthorized', onUnauthorized)
  }, [])
  return <Ctx.Provider value={{ user, login, changePassword, logout }}>{children}</Ctx.Provider>
}

export function useAuth() {
  const v = useContext(Ctx)
  if (!v) throw new Error('AuthProvider missing')
  return v
}
