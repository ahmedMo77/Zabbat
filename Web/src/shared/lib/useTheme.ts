import { useCallback, useEffect, useState } from 'react'

export type Theme = 'light' | 'dark'

const KEY = 'zabbat_admin_theme'

/** الاختيار المحفوظ، والافتراضي نهاري مهما كان إعداد النظام. */
function storedTheme(): Theme {
  try {
    return localStorage.getItem(KEY) === 'dark' ? 'dark' : 'light'
  } catch {
    return 'light'
  }
}

/**
 * وضع العرض للوحة: نهاري (الافتراضي) أو ليلي.
 *
 * الاختيار بيتحفظ في localStorage وبيتطبق على <html data-theme>، والـ CSS بيقرأ
 * منه. مفيش أي اعتماد على prefers-color-scheme، فاللي يختاره المستخدم هو اللي
 * بيمشي حتى لو نظامه معاكس.
 */
export function useTheme() {
  const [theme, setTheme] = useState<Theme>(storedTheme)

  useEffect(() => {
    document.documentElement.dataset.theme = theme
  }, [theme])

  // لو اللوحة مفتوحة في تاب تاني واتغيّر الوضع هناك، نتابع نفس الاختيار.
  useEffect(() => {
    const onStorage = (e: StorageEvent) => {
      if (e.key === KEY) setTheme(storedTheme())
    }
    window.addEventListener('storage', onStorage)
    return () => window.removeEventListener('storage', onStorage)
  }, [])

  const toggle = useCallback(() => {
    setTheme((prev) => {
      const next: Theme = prev === 'dark' ? 'light' : 'dark'
      try {
        localStorage.setItem(KEY, next)
      } catch {
        /* التخزين مقفول في المتصفح: بنكمل بالوضع الجديد للجلسة دي بس. */
      }
      return next
    })
  }, [])

  return { theme, toggle }
}
