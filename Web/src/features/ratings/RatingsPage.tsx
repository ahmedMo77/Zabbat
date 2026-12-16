import { useState } from 'react'
import { useQuery } from '@tanstack/react-query'
import { api } from '../../shared/api/client'
import { useServices } from '../../shared/lib/useServices'
import { Stars } from '../../shared/ui/Stars'

export function RatingsPage() {
  const requests = useQuery({ queryKey: ['requests'], queryFn: api.listRequests })
  const techs = useQuery({ queryKey: ['technicians'], queryFn: api.listTechnicians })
  const customers = useQuery({ queryKey: ['customers'], queryFn: api.listCustomers })
  const svc = useServices()
  const [techId, setTechId] = useState('')
  const [stars, setStars] = useState(0)

  if (requests.isLoading) return <p className="muted">جاري التحميل...</p>
  const tname = (id?: string) => techs.data?.find((t) => t.id === id)?.name ?? '-'
  const cname = (id: string) => customers.data?.find((c) => c.id === id)?.name ?? '-'
  const rated = (requests.data ?? []).filter((r) => r.rating !== undefined)
  const shown = rated
    .filter((r) => (!techId || r.technicianId === techId) && (!stars || r.rating === stars))
    .sort((a, b) => b.createdAt.localeCompare(a.createdAt))
  const avg = shown.length ? shown.reduce((s, r) => s + (r.rating ?? 0), 0) / shown.length : 0
  const dist = [5, 4, 3, 2, 1].map((n) => ({ n, c: rated.filter((r) => r.rating === n).length }))
  const max = Math.max(1, ...dist.map((d) => d.c))

  return (
    <>
      <div className="page-head">
        <h1>التقييمات</h1>
        <p className="muted">تقييمات العملاء للفنيين وملاحظاتهم.</p>
      </div>
      <div className="grid2">
        <div className="panel center">
          <b className="big">{shown.length ? avg.toFixed(1) : '-'}</b>
          <Stars value={avg} size={26} />
          <small className="muted">{shown.length} تقييم</small>
        </div>
        <div className="panel">
          <div className="hbars">
            {dist.map((d) => (
              <div key={d.n} className="hbar">
                <span>{d.n} ★</span>
                <div className="track"><div style={{ width: `${(d.c / max) * 100}%` }} /></div>
                <b>{d.c}</b>
              </div>
            ))}
          </div>
        </div>
      </div>
      <div className="toolbar">
        <select value={techId} onChange={(e) => setTechId(e.target.value)} aria-label="الفني">
          <option value="">كل الفنيين</option>
          {techs.data?.map((t) => <option key={t.id} value={t.id}>{t.name}</option>)}
        </select>
        <select value={stars} onChange={(e) => setStars(Number(e.target.value))} aria-label="عدد النجوم">
          <option value={0}>كل التقييمات</option>
          {[5, 4, 3, 2, 1].map((n) => <option key={n} value={n}>{n} نجوم</option>)}
        </select>
      </div>
      {shown.length === 0 && <p className="muted">مفيش تقييمات مطابقة.</p>}
      {shown.length > 40 && <p className="muted">بنعرض أحدث 40 تقييم من {shown.length}.</p>}
      <div className="reviews">
        {shown.slice(0, 40).map((r) => (
          <article key={r.id} className="review">
            <Stars value={r.rating ?? 0} size={20} />
            <p className={r.reviewNote ? 'note' : 'note muted'}>{r.reviewNote ?? 'من غير ملاحظات'}</p>
            <small className="muted">
              {tname(r.technicianId)} · {svc.name(r.serviceType)} · {cname(r.customerId)} · {new Date(r.createdAt).toLocaleDateString('ar-EG-u-nu-latn')}
            </small>
          </article>
        ))}
      </div>
    </>
  )
}
