import { NavLink, Navigate, Outlet } from 'react-router-dom'
import { useAuth } from '../features/auth/AuthContext'
import { Brand } from '../shared/ui/Brand'
import { useTheme } from '../shared/lib/useTheme'

const links = [
  ['/', 'لوحة التحكم'],
  ['/requests', 'الطلبات'],
  ['/conflicts', 'الفلوس والخلافات'],
  ['/technicians', 'الفنيين'],
  ['/services', 'المهن'],
  ['/customers', 'العملاء'],
  ['/ratings', 'التقييمات'],
  ['/settings', 'سعر الزيارة'],
] as const

/** أيقونتين صغيرتين للوضع الليلي والنهاري. */
function MoonIcon() {
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true">
      <path d="M21 12.8A8.5 8.5 0 1 1 11.2 3a6.6 6.6 0 0 0 9.8 9.8Z" />
    </svg>
  )
}

function SunIcon() {
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true">
      <circle cx="12" cy="12" r="4" />
      <path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4" />
    </svg>
  )
}

export function Layout() {
  const { user, logout } = useAuth()
  const { theme, toggle } = useTheme()
  if (!user) return <Navigate to="/login" replace />
  const nextLabel = theme === 'dark' ? 'الوضع النهاري' : 'الوضع الليلي'
  return (
    <div className="shell">
      <aside>
        <Brand />
        <nav>
          {links.map(([to, label]) => <NavLink key={to} to={to} end={to === '/'}>{label}</NavLink>)}
        </nav>
        <div className="side-foot">
          <button className="theme-btn" onClick={toggle} aria-label={nextLabel} title={nextLabel}>
            {theme === 'dark' ? <SunIcon /> : <MoonIcon />}
            <span>{nextLabel}</span>
          </button>
          <button className="logout" onClick={logout}>تسجيل خروج</button>
        </div>
      </aside>
      <main><Outlet /></main>
    </div>
  )
}
