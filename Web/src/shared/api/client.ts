import type { Customer, RequestStatus, Service, ServiceRequest, Settings, Technician, VisitFeeSettings, VisitFeeBasis } from '../types'
import { tradeLabel } from '../lib/tradeNames'

/**
  * The real API layer on Zabbat backend (.NET 8).
  * The address comes from VITE_API_URL, defaulting to http://localhost:5080.
 */
/**
 * The admin is served from the same site as the API (under /admin), so calls go out as
 * relative /api/... paths on whatever origin served the page. That keeps a domain change
 * free of rebuilds, and no host is baked into the bundle.
 *
 * VITE_API_URL stays as an optional override for local work against a backend on another port.
 */
const BASE = ((import.meta.env.VITE_API_URL as string | undefined) ?? '').replace(/\/+$/, '')

/** What error messages name: the current origin when no VITE_API_URL override is set. */
const baseLabel = () => BASE || (typeof window === 'undefined' ? '' : window.location.origin)
const TOKEN_KEY = 'zabbat_admin_token'

export const getToken = () => localStorage.getItem(TOKEN_KEY)
export const setToken = (t: string | null) => (t ? localStorage.setItem(TOKEN_KEY, t) : localStorage.removeItem(TOKEN_KEY))

async function request<T>(method: string, path: string, body?: unknown): Promise<T> {
  const token = getToken()
  let res: Response
  try {
    res = await fetch(BASE + path, {
      method,
      headers: {
        'Content-Type': 'application/json',
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
      },
      body: body === undefined ? undefined : JSON.stringify(body),
    })
  } catch {
    throw new Error(`مش قادر أوصل للسيرفر (${baseLabel()}). اتأكد إن الباك شغال.`)
  }
  const isAuth = path.startsWith('/api/auth/')
  if (res.status === 429) {
    const d = await res.json().catch(() => null)
    throw new Error(
      d?.code === 'network_throttled'
        ? 'محاولات دخول غلط كتير من الشبكة دي. جرب تاني بعد ربع ساعة.'
        : d?.code === 'account_locked'
          ? 'الحساب اتقفل مؤقتًا بعد محاولات دخول غلط. جرب تاني بعد ربع ساعة.'
          : d?.message || 'محاولات كتير. جرب تاني بعد شوية.',
    )
  }
  if (res.status === 403 && !isAuth) {
    const d = await res.clone().json().catch(() => null)
    if (d?.code === 'password_change_required') {
      setToken(null)
      sessionStorage.removeItem('zabbat_admin_user')
      if (typeof window !== 'undefined') window.dispatchEvent(new Event('zabbat:unauthorized'))
      throw new Error('لازم تغيّر الباسورد الأول. سجّل دخول تاني.')
    }
  }
  if (res.status === 401 && isAuth) {
    const d = await res.json().catch(() => null)
    throw new Error(d?.code === 'invalid_credentials' ? 'الإيميل أو الباسورد غلط.' : d?.message || 'الإيميل أو الباسورد غلط.')
  }
  if (res.status === 401) {
    setToken(null)
    sessionStorage.removeItem('zabbat_admin_user')
    // We notify the AuthProvider so it sends the user to the login screen instead of leaving him on a page full of errors.
    if (typeof window !== 'undefined') window.dispatchEvent(new Event('zabbat:unauthorized'))
    throw new Error('الجلسة انتهت. سجّل دخول تاني.')
  }
  const text = await res.text()
  const data = text ? JSON.parse(text) : null
  if (!res.ok) throw new Error((data && data.message) || `خطأ من السيرفر (${res.status})`)
  return data as T
}

const api0 = <T>(path: string) => request<T>('GET', path)
const apiPost = <T>(path: string, body?: unknown) => request<T>('POST', path, body ?? {})
const apiPut = <T>(path: string, body: unknown) => request<T>('PUT', path, body)

// ------------------------------------------------------------ mapping

const toStatus = (raw: string): RequestStatus =>
  ({
    Pending: 'pending',
    Assigned: 'assigned',
    OnTheWay: 'onTheWay',
    Arrived: 'arrived',
    InProgress: 'inProgress',
    QuotePending: 'quoted',
    QuoteAccepted: 'inProgress',
    QuoteRefused: 'quoteRefused',
    AwaitingApproval: 'awaitingConfirmation',
    AwaitingConfirmation: 'awaitingConfirmation',
    AwaitingCustomerConfirmation: 'awaitingConfirmation',
    PriceDisputed: 'priceDisputed',
    Completed: 'closed',
    Closed: 'closed',
    ResolvedByAdmin: 'resolvedByAdmin',
    Refused: 'declinedRepair',
    Cancelled: 'cancelled',
  } as Record<string, RequestStatus>)[raw] ?? 'pending'

const toFeeRule = (mode: string) =>
  mode === 'IncludedInRepair' ? 'deduct' : mode === 'Free' ? 'waive' : 'add'

const toSettings = (j: any): Settings => ({
  visitFee: j.visitFeeAmount,
  visitFeeRule: toFeeRule(j.visitFeeMode),
  visitFeeNote: j.visitFeeNote ?? '',
})

const toRequest = (j: any): ServiceRequest => ({
  id: j.id,
  number: j.requestNumber ?? undefined,
  serviceType: j.tradeId,
  details: j.description,
  address: j.addressDetails,
  visitFee: j.visitFee?.amount ?? j.visitFeeAmount ?? 0,
  visitFeeRule: toFeeRule(j.visitFee?.mode ?? j.visitFeeMode),
  status: toStatus(j.status),
  createdAt: j.createdAt,
  customerId: j.customer?.id ?? '',
  contactPhone: j.contactPhone ?? undefined,
  technicianId: j.technician?.id,
  collectedAmount: j.collectedAmount ?? j.totalAmount ?? undefined,
  priceDisputed: j.status === 'PriceDisputed',
  customerName: j.customer?.fullName ?? undefined,
  technicianName: j.technician?.fullName ?? j.technicianName ?? undefined,
  quotedAmount: j.quotedAmount ?? undefined,
  confirmedAmount: j.confirmedAmount ?? undefined,
  conflictDelta: j.conflictDelta ?? undefined,
  conflictReason: j.conflictReason ?? undefined,
  finalAmount: j.finalAmount ?? undefined,
  resolution: j.resolution ?? undefined,
  repairAmount: j.repairAmount ?? undefined,
  statusLabel: j.statusLabel ?? undefined,
  rating: j.rating?.stars,
  reviewNote: j.rating?.comment ?? undefined,
})

const toTechnician = (j: any): Technician => ({
  id: j.id,
  name: j.fullName,
  phone: j.phone,
  email: j.email,
  nationalId: j.nationalId ?? '',
  services: (j.trades ?? []).map((t: any) => t.id),
  cities: [],
  active: !j.isSuspended,
  // Straight from the API: recomputing in the browser only counts the requests on this page.
  ratingAverage: Number(j.ratingAverage ?? 0),
  ratingsCount: Number(j.ratingsCount ?? 0),
})

const toCustomer = (j: any): Customer => ({
  id: j.id,
  name: j.fullName,
  email: j.email ?? '',
  phone: j.phone ?? '',
  blocked: Boolean(j.isBlocked ?? j.blocked),
})

const toService = (j: any): Service => ({
  id: j.id,
  name: j.name,
  iconKey: j.iconKey ?? undefined,
  label: tradeLabel(j.name, j.iconKey),
  active: j.isActive !== false,
})

/** Requests come back from the backend as summaries without customer data, so we fetch each request's details. */
async function withDetails(summaries: any[]): Promise<ServiceRequest[]> {
  const rows = await Promise.all(
    summaries.map(async (s) => {
      try {
        return toRequest(await api0<any>(`/api/requests/${s.id}`))
      } catch {
        return toRequest(s)
      }
    }),
  )
  return rows
}

export const api = {
  // ---------------------------------------------------------------- auth
  async login(email: string, password: string): Promise<{ token: string; name: string; role: string; mustChangePassword: boolean }> {
    const r = await apiPost<any>('/api/auth/login', { email: email.trim(), password })
    setToken(r.accessToken)
    return { token: r.accessToken, name: r.user.fullName, role: r.user.role, mustChangePassword: r.mustChangePassword === true }
  },
  async changePassword(currentPassword: string, newPassword: string): Promise<void> {
    await apiPost('/api/auth/change-password', { currentPassword, newPassword })
  },
  logout() {
    setToken(null)
  },

  // ------------------------------------------------------------ requests
  async listRequests(): Promise<ServiceRequest[]> {
    const summaries = await api0<any[]>('/api/admin/requests?take=200')
    return withDetails(summaries)
  },
  async getRequest(id: string): Promise<ServiceRequest | undefined> {
    return toRequest(await api0<any>(`/api/requests/${id}`))
  },
  async assignRequest(id: string, technicianId: string, _expectedArrival?: string): Promise<void> {
    // Backend v2 does not record an expected arrival time, so assignment ignores it (a note is sent instead).
    await apiPost(`/api/admin/requests/${id}/assign`, { technicianId })
  },
  async resolveDispute(id: string, action: 'reopen' | 'complete' | 'refuse', totalAmount?: number): Promise<void> {
    await apiPost(`/api/admin/requests/${id}/resolve-dispute`, { action, totalAmount })
  },
  /** Settling an amount dispute: upheld (the amount the technician recorded) or adjusted (with a final amount). */
  async resolveConflict(id: string, resolution: 'upheld' | 'adjusted', note: string, finalAmount?: number): Promise<void> {
    await apiPost(`/api/admin/requests/${id}/resolve`, { resolution, note, finalAmount: resolution === 'adjusted' ? finalAmount : null })
  },

  // --------------------------------------------------------- technicians
  async listTechnicians(): Promise<Technician[]> {
    return (await api0<any[]>('/api/admin/technicians')).map(toTechnician)
  },
  async createTechnician(t: Omit<Technician, 'id' | 'active' | 'ratingAverage' | 'ratingsCount'>): Promise<{ technician: Technician; password: string }> {
    const r = await apiPost<any>('/api/admin/technicians', {
      fullName: t.name,
      email: t.email,
      phone: t.phone,
      nationalId: t.nationalId || null,
      tradeIds: t.services,
    })
    return { technician: toTechnician(r.technician), password: r.generatedPassword }
  },
  /** Admin-issued temporary password for a technician, same response shape as the customer one. */
  async resetTechnicianPassword(id: string): Promise<string> {
    const r = await apiPost<any>(`/api/admin/technicians/${id}/reset-password`)
    return (r?.temporaryPassword ?? '') as string
  },
  async setTechnicianActive(id: string, active: boolean): Promise<void> {
    await apiPost(`/api/admin/technicians/${id}/${active ? 'activate' : 'suspend'}`, active ? {} : { reason: 'إيقاف من لوحة الإدارة' })
  },
  /** Trying the technician sign-in from the same admin screen (it uses the real /api/auth/login). */
  async technicianLogin(email: string, password: string): Promise<{ ok: boolean; message: string }> {
    try {
      const r = await apiPost<any>('/api/auth/login', { email: email.trim(), password })
      return { ok: true, message: `أهلا ${r.user.fullName}، تم الدخول` }
    } catch (e) {
      return { ok: false, message: (e as Error).message }
    }
  },

  // ----------------------------------------------------------- customers
  async listCustomers(): Promise<Customer[]> {
    return (await api0<any[]>('/api/admin/customers')).map(toCustomer)
  },
  /** Admin-issued temporary password for a customer. The plaintext comes back once and is not stored. */
  async resetCustomerPassword(id: string): Promise<string> {
    const r = await apiPost<any>(`/api/admin/customers/${id}/reset-password`)
    return (r?.temporaryPassword ?? '') as string
  },
  async setCustomerBlocked(id: string, blocked: boolean): Promise<void> {
    await apiPost(`/api/admin/customers/${id}/${blocked ? 'block' : 'unblock'}`, blocked ? { reason: 'حجب من لوحة الإدارة' } : {})
  },

  // -------------------------------------------------------------- trades
  async listServices(): Promise<Service[]> {
    return (await api0<any[]>('/api/admin/trades')).map(toService)
  },
  async createService(name: string): Promise<void> {
    await apiPost('/api/admin/trades', { name: name.trim(), sortOrder: 99 })
  },
  async updateService(id: string, patch: Partial<Pick<Service, 'name' | 'active'>>): Promise<void> {
    const all = await api0<any[]>('/api/admin/trades')
    const cur = all.find((t) => t.id === id)
    if (!cur) return
    await apiPut(`/api/admin/trades/${id}`, {
      name: patch.name ?? cur.name,
      iconKey: cur.iconKey ?? null,
      description: cur.description ?? null,
      sortOrder: cur.sortOrder ?? 0,
      isActive: patch.active ?? cur.isActive,
    })
  },

  // ------------------------------------------------------------ settings
  async getSettings(): Promise<Settings> {
    return toSettings(await api0<any>('/api/admin/settings'))
  },
  async saveSettings(s: Settings): Promise<void> {
    const mode = s.visitFeeRule === 'deduct' ? 'IncludedInRepair' : s.visitFeeRule === 'waive' ? 'Free' : 'AddedOnTop'
    await apiPut('/api/admin/settings', { visitFeeAmount: s.visitFee, visitFeeMode: mode, visitFeeNote: s.visitFeeNote })
  },

  /** The visit fee: a flat basis or per trade. */
  async getVisitFeeSettings(): Promise<VisitFeeSettings> {
    const j = await api0<any>('/api/admin/settings/visit-fee')
    return {
      mode: (j.mode ?? 'fixed') as VisitFeeBasis,
      amount: j.amount ?? 0,
      perTrade: (j.perTrade ?? []).map((t: any) => ({ tradeId: t.tradeId, tradeName: t.tradeName ?? '', amount: t.amount ?? 0 })),
    }
  },
  async saveVisitFeeSettings(v: VisitFeeSettings): Promise<void> {
    await apiPut('/api/admin/settings/visit-fee', {
      mode: v.mode,
      amount: v.amount,
      perTrade: v.mode === 'perTrade' ? v.perTrade.map((t) => ({ tradeId: t.tradeId, amount: t.amount })) : [],
    })
  },

  // ----------------------------------------------------------- dashboard
  async getDashboard(from?: Date, to?: Date): Promise<any> {
    const q = from && to ? `?${new URLSearchParams({ from: from.toISOString(), to: new Date(to.getFullYear(), to.getMonth(), to.getDate(), 23, 59, 59, 999).toISOString() })}` : ''
    return api0<any>('/api/admin/dashboard' + q)
  },
}
