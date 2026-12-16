import { useState } from 'react'
import { useQuery } from '@tanstack/react-query'
import { Link } from 'react-router-dom'
import { api } from '../../shared/api/client'
import { egp } from '../../shared/lib/money'
import { DONE_STATUSES, VISIT_ONLY_STATUSES } from '../../shared/types'
import { AreaChart, BarChart, Donut, HBars } from '../../shared/ui/charts'
import { useServices } from '../../shared/lib/useServices'
import { Stars } from '../../shared/ui/Stars'
import { analytics, dayKey, rangeFor } from './analytics'
import type { Period } from './analytics'

const periods: [Period, string][] = [['today', 'اليوم'], ['7d', 'آخر 7 أيام'], ['30d', 'آخر 30 يوم'], ['custom', 'فترة محددة']]

function Stat({ label, value, hint, tone, to }: { label: string; value: string | number; hint?: string; tone?: 'warn' | 'total'; to?: string }) {
  const body = (
    <>
      <span>{label}</span>
      <b>{value}</b>
      {hint && <small>{hint}</small>}
    </>
  )
  return to ? <Link to={to} className={`stat clickable ${tone ?? ''}`}>{body}</Link> : <div className={`stat ${tone ?? ''}`}>{body}</div>
}

const OPEN = 'assigned,onTheWay,arrived,inProgress,awaitingConfirmation'
const link = (p: Record<string, string>) => `/requests?${new URLSearchParams(p).toString()}`

export function DashboardPage() {
  const requests = useQuery({ queryKey: ['requests'], queryFn: api.listRequests })
  const techs = useQuery({ queryKey: ['technicians'], queryFn: api.listTechnicians })
  const customers = useQuery({ queryKey: ['customers'], queryFn: api.listCustomers })
  const svc = useServices()
  const [period, setPeriod] = useState<Period>('7d')
  const todayKey = dayKey(new Date())
  const [from, setFrom] = useState(todayKey)
  const [to, setTo] = useState(todayKey)

  const rng = rangeFor(period, from, to)
  const dash = useQuery({ queryKey: ['dashboard', rng.start.getTime(), rng.end.getTime()], queryFn: () => api.getDashboard(rng.start, rng.end) })

  if (requests.isLoading || techs.isLoading || svc.isLoading) return <p className="muted">جاري التحميل...</p>
  const all = requests.data ?? []
  const tech = techs.data ?? []

  const t0 = rangeFor('today', '', '')
  const today = analytics(all, tech, svc.all, t0.start, t0.end)
  const { start, end } = rangeFor(period, from, to)
  const a = analytics(all, tech, svc.all, start, end)
  const money = dash.data?.range
  const moneyToday = dash.data?.today
  const m = (v?: number) => (v === undefined ? '-' : egp(v))
  const pending = all.filter((r) => r.status === 'pending').length
  const tk = dayKey(t0.start)
  const rk = { from: dayKey(start), to: dayKey(end) }
  const completion = a.list.length ? Math.round((a.finished / a.list.length) * 100) : 0

  return (
    <>
      <div className="page-head">
        <h1>لوحة التحكم</h1>
        <p className="muted">ملخص شغل Zabbat النهارده وتحليل الفترة اللي تختارها.</p>
      </div>

      <section>
        <h2>النهارده</h2>
        <div className="stats today">
          <Stat label="طلبات النهارده" value={today.list.length} hint="اضغط للعرض" to={link({ from: tk, to: tk })} />
          <Stat label="محتاجة تعيين فني" value={pending} tone={pending ? 'warn' : undefined} hint={pending ? 'كل الأيام، اضغط للتعيين' : 'مفيش طلبات معلقة'} to={link({ status: 'pending' })} />
          <Stat label="شغالة دلوقتي" value={today.open} hint="النهارده" to={link({ from: tk, to: tk, status: OPEN })} />
          <Stat label="خلصت النهارده" value={today.finished} to={link({ from: tk, to: tk, status: DONE_STATUSES.join(',') })} />
          <Stat label="إيراد النهارده" value={m(moneyToday?.revenue)} />
          <Stat label="رسوم زيارة النهارده" value={m(moneyToday?.refusedVisitFees)} hint="من عروض اترفضت" />
        </div>
      </section>

      <section>
        <div className="toolbar">
          <h2>تحليل الفترة</h2>
          <div className="seg" role="group" aria-label="الفترة">
            {periods.map(([k, label]) => (
              <button key={k} className={period === k ? 'sel' : ''} onClick={() => setPeriod(k)}>{label}</button>
            ))}
          </div>
          {period === 'custom' && (
            <div className="range">
              <label>من <input type="date" value={from} max={to} onChange={(e) => setFrom(e.target.value)} /></label>
              <label>إلى <input type="date" value={to} min={from} max={todayKey} onChange={(e) => setTo(e.target.value)} /></label>
            </div>
          )}
        </div>

        <div className="stats">
          <Stat label="إجمالي الطلبات" value={a.list.length} hint={`${a.days} يوم`} to={link(rk)} />
          <Stat label="طلبات اكتملت" value={a.finished} hint={`${completion}% من الطلبات`} to={link({ ...rk, status: DONE_STATUSES.join(',') })} />
          <Stat label="رفض التصليح" value={a.declined} hint="زيارة فقط" to={link({ ...rk, status: VISIT_ONLY_STATUSES.join(',') })} />
          <Stat label="ملغية" value={a.cancelled} to={link({ ...rk, status: 'cancelled' })} />
          <div className="stat">
            <span>متوسط التقييم</span>
            <b>{a.ratedCount ? a.avgRating.toFixed(1) : '-'}</b>
            {a.ratedCount ? <Stars value={a.avgRating} size={16} /> : <small>مفيش تقييمات</small>}
          </div>
        </div>

        <div className="stats money">
          <Stat label="الإيراد" value={m(money?.revenue)} hint="من الشغل اللي اتقفل" />
          <Stat label="رسوم الزيارة من العروض المرفوضة" value={m(money?.refusedVisitFees)} hint="فلوس زيارات من غير تصليح. مش جزء من الإيراد." />
          <Stat label="الإجمالي" value={m(money?.totalCollected)} hint="الإيراد + رسوم الزيارة" tone="total" />
        </div>

        <div className="grid2">
          <div className="panel">
            <h3>الطلبات يوميا</h3>
            <div className="ltr"><BarChart data={a.perDay.map((d) => ({ label: d.label, value: d.requests }))} /></div>
          </div>
          <div className="panel">
            <h3>الإيراد يوميا</h3>
            <div className="ltr"><AreaChart data={a.perDay.map((d) => ({ label: d.label, value: d.revenue }))} unit=" ج.م" /></div>
          </div>
          <div className="panel">
            <h3>حالة الطلبات</h3>
            <Donut
              data={[
                { label: 'اكتملت', value: a.finished, color: 'var(--donut-1)' },
                { label: 'شغالة', value: a.open, color: 'var(--donut-2)' },
                { label: 'منتظرة تعيين', value: a.pendingCount, color: 'var(--donut-3)' },
                { label: 'رفض التصليح', value: a.declined, color: 'var(--donut-4)' },
                { label: 'ملغية', value: a.cancelled, color: 'var(--donut-5)' },
              ]}
            />
          </div>
          <div className="panel">
            <h3>الطلبات حسب الخدمة</h3>
            <HBars data={a.services} />
          </div>
        </div>

        <div className="toolbar">
          <h2>أفضل الفنيين في كل مهنة</h2>
          <Link to="/services">إدارة المهن</Link>
        </div>
        <div className="grid2">
          {a.boardByService.map(({ service, rows }) => (
            <div className="panel" key={service.id}>
              <h3>{service.label}{!service.active && <small className="muted"> (موقوفة)</small>}</h3>
              {rows.length === 0 ? (
                <p className="muted">مفيش شغل مكتمل في الفترة دي.</p>
              ) : (
                <table className="tbl">
                  <thead><tr><th>الفني</th><th>شغل مكتمل</th><th>الإيراد</th><th>التقييم</th></tr></thead>
                  <tbody>
                    {rows.slice(0, 5).map((b, i) => (
                      <tr key={b.id}>
                        <td>{i + 1}. {b.name}</td>
                        <td>{b.jobs}</td>
                        <td>{egp(b.revenue)}</td>
                        <td>{b.ratings ? <><Stars value={b.rating} size={15} /> <small className="muted">({b.ratings})</small></> : '-'}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              )}
            </div>
          ))}
        </div>
        <p className="muted">إجمالي العملاء المسجلين: {customers.data?.length ?? '-'} · الفنيين: {tech.length}</p>
      </section>
    </>
  )
}
