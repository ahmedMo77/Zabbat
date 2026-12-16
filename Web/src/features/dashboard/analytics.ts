import { collected } from '../../shared/lib/money'
import { DONE_STATUSES, OPEN_STATUSES, VISIT_ONLY_STATUSES } from '../../shared/types'
import type { Service, ServiceRequest, Technician } from '../../shared/types'

export type Period = 'today' | '7d' | '30d' | 'custom'

export const dayKey = (d: Date) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`
const startOfDay = (d: Date) => new Date(d.getFullYear(), d.getMonth(), d.getDate())

export function rangeFor(period: Period, from: string, to: string): { start: Date; end: Date } {
  const today = startOfDay(new Date())
  if (period === 'custom' && from && to) {
    const s = startOfDay(new Date(from))
    const e = startOfDay(new Date(to))
    return s <= e ? { start: s, end: e } : { start: e, end: s }
  }
  const days = period === 'today' ? 1 : period === '7d' ? 7 : 30
  const start = new Date(today)
  start.setDate(start.getDate() - (days - 1))
  return { start, end: today }
}

export function inRange(r: ServiceRequest, start: Date, end: Date) {
  // Compared by day rather than by instant, so timezone differences between the backend and the browser do not break the stats.
  const k = dayKey(new Date(r.createdAt))
  return k >= dayKey(start) && k <= dayKey(end)
}

export function analytics(all: ServiceRequest[], techs: Technician[], svcs: Service[], start: Date, end: Date) {
  const list = all.filter((r) => inRange(r, start, end))
  const days: Date[] = []
  for (let d = new Date(start); d <= end && days.length < 120; d.setDate(d.getDate() + 1)) days.push(new Date(d))
  const perDay = days.map((d) => {
    const k = dayKey(d)
    const rs = list.filter((r) => dayKey(new Date(r.createdAt)) === k)
    return { label: `${d.getDate()}/${d.getMonth() + 1}`, requests: rs.length, revenue: rs.reduce((s, r) => s + collected(r), 0) }
  })
  const count = (s: ServiceRequest['status']) => list.filter((r) => r.status === s).length
  const finished = list.filter((r) => DONE_STATUSES.includes(r.status)).length
  const declined = list.filter((r) => VISIT_ONLY_STATUSES.includes(r.status)).length
  const cancelled = count('cancelled')
  const open = list.filter((r) => OPEN_STATUSES.includes(r.status)).length
  const pendingCount = count('pending')
  const rated = list.filter((r) => r.rating !== undefined)
  const avgRating = rated.length ? rated.reduce((s, r) => s + (r.rating ?? 0), 0) / rated.length : 0
  const revenue = list.reduce((s, r) => s + collected(r), 0)
  const services = svcs
    .map((sv) => ({ label: sv.label, value: list.filter((r) => r.serviceType === sv.id).length, active: sv.active }))
    .filter((x) => x.active || x.value > 0)
  const rowFor = (t: Technician, rs: ServiceRequest[]) => {
    const mine = rs.filter((r) => r.technicianId === t.id)
    const ratedMine = mine.filter((r) => r.rating !== undefined)
    return {
      id: t.id,
      name: t.name,
      jobs: mine.filter((r) => DONE_STATUSES.includes(r.status)).length,
      revenue: mine.reduce((s, r) => s + collected(r), 0),
      rating: ratedMine.length ? ratedMine.reduce((s, r) => s + (r.rating ?? 0), 0) / ratedMine.length : 0,
      ratings: ratedMine.length,
    }
  }
  /** The best technicians per trade (work done in that trade only). */
  const boardByService = svcs
    .map((sv) => {
      const rs = list.filter((r) => r.serviceType === sv.id)
      const rows = techs
        .filter((t) => rs.some((r) => r.technicianId === t.id))
        .map((t) => rowFor(t, rs))
        .filter((b) => b.jobs > 0)
        .sort((a, b) => b.jobs - a.jobs || b.rating - a.rating)
      return { service: sv, rows }
    })
    .filter((x) => x.service.active || x.rows.length > 0)
  return { list, perDay, finished, declined, cancelled, open, avgRating, ratedCount: rated.length, revenue, services, boardByService, pendingCount, days: days.length }
}
