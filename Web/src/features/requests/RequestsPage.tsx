import { useQuery } from '@tanstack/react-query'
import { Link, useSearchParams } from 'react-router-dom'
import { api } from '../../shared/api/client'
import { egp } from '../../shared/lib/money'
import { statusLabels } from '../../shared/types'
import type { RequestStatus } from '../../shared/types'
import { useServices } from '../../shared/lib/useServices'
import { StatusBadge } from '../../shared/ui/StatusBadge'

export function RequestsPage() {
  const [params, setParams] = useSearchParams()
  const status = params.get('status') ?? ''
  const q = params.get('q') ?? ''
  const from = params.get('from') ?? ''
  const to = params.get('to') ?? ''
  const service = params.get('service') ?? ''
  const svc = useServices()
  const statuses = status ? status.split(',') : []
  const dayOf = (iso: string) => {
    const d = new Date(iso)
    return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`
  }
  const requests = useQuery({ queryKey: ['requests'], queryFn: api.listRequests })
  const customers = useQuery({ queryKey: ['customers'], queryFn: api.listCustomers })
  const techs = useQuery({ queryKey: ['technicians'], queryFn: api.listTechnicians })

  if (requests.isLoading) return <p className="muted">جاري التحميل...</p>
  const cname = (id: string) => customers.data?.find((c) => c.id === id)?.name ?? '-'
  const tname = (id?: string) => (id ? techs.data?.find((t) => t.id === id)?.name ?? '-' : '-')
  const set = (k: string, v: string) => {
    const next = new URLSearchParams(params)
    if (v) next.set(k, v)
    else next.delete(k)
    setParams(next, { replace: true })
  }
  const conflicts = (requests.data ?? []).filter((r) => r.status === 'priceDisputed')
  const rows = (requests.data ?? [])
    .filter((r) => statuses.length === 0 || statuses.includes(r.status))
    .filter((r) => !service || r.serviceType === service)
    .filter((r) => (!from || dayOf(r.createdAt) >= from) && (!to || dayOf(r.createdAt) <= to))
    .filter((r) => !q || [r.id, r.number ?? '', r.details, r.address, cname(r.customerId)].some((s) => s.includes(q)))
    .sort((a, b) => b.createdAt.localeCompare(a.createdAt))

  return (
    <>
      <div className="page-head"><h1>الطلبات</h1></div>
      {conflicts.length > 0 && (
        <Link to="/conflicts" className="conflict-banner">
          <strong>{conflicts.length} طلب فيه خلاف على المبلغ مستني قرارك</strong>
          <span>افتح شاشة الفلوس والخلافات</span>
        </Link>
      )}
      <div className="toolbar">
        <input placeholder="ابحث بالعميل أو العنوان أو المشكلة" value={q} onChange={(e) => set('q', e.target.value)} />
        <select value={statuses.length > 1 ? 'multi' : status} onChange={(e) => set('status', e.target.value)} aria-label="الحالة">
          <option value="">كل الحالات</option>
          {statuses.length > 1 && <option value="multi" disabled>شغالة (أكتر من حالة)</option>}
          {(Object.keys(statusLabels) as RequestStatus[]).map((s) => <option key={s} value={s}>{statusLabels[s]}</option>)}
        </select>
        <select value={service} onChange={(e) => set('service', e.target.value)} aria-label="المهنة">
          <option value="">كل المهن</option>
          {svc.all.map((s) => <option key={s.id} value={s.id}>{s.label}</option>)}
        </select>
        <label className="inline">من <input type="date" value={from} onChange={(e) => set('from', e.target.value)} /></label>
        <label className="inline">إلى <input type="date" value={to} onChange={(e) => set('to', e.target.value)} /></label>
        {params.size > 0 && <button className="link" onClick={() => setParams({}, { replace: true })}>مسح الفلاتر</button>}
        <span className="muted">{rows.length} طلب</span>
      </div>
      <div className="table-wrap">
        <table className="tbl">
          <thead><tr><th>#</th><th>التاريخ</th><th>العميل</th><th>الخدمة</th><th>الفني</th><th>الحالة</th><th>سعر الزيارة</th><th /></tr></thead>
          <tbody>
            {rows.slice(0, 100).map((r) => (
              <tr key={r.id}>
                <td>{r.number ?? r.id}</td>
                <td>{new Date(r.createdAt).toLocaleDateString('ar-EG-u-nu-latn')}</td>
                <td>{cname(r.customerId)}</td>
                <td>{svc.name(r.serviceType)}</td>
                <td>{tname(r.technicianId)}</td>
                <td><StatusBadge status={r.status} /></td>
                <td>{egp(r.visitFee)}</td>
                <td><Link to={`/requests/${r.id}`}>تفاصيل</Link></td>
              </tr>
            ))}
          </tbody>
        </table>
        {rows.length === 0 && <p className="muted pad">مفيش طلبات مطابقة.</p>}
      </div>
    </>
  )
}
