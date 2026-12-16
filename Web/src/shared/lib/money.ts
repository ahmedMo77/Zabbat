import { DONE_STATUSES } from '../types'
import type { ServiceRequest } from '../types'

/** The amount collected for a request according to its status and the visit-fee rule. */
export function collected(r: ServiceRequest): number {
  if (DONE_STATUSES.includes(r.status)) return r.finalAmount ?? r.confirmedAmount ?? r.collectedAmount ?? 0
  return 0
}

export const egp = (n: number) => `${Math.round(n).toLocaleString('en-US')} ج.م`
