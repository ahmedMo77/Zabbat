import { statusLabels } from '../types'
import type { RequestStatus } from '../types'

const tone: Record<RequestStatus, string> = {
  pending: 'warn',
  assigned: 'info',
  onTheWay: 'info',
  arrived: 'info',
  inProgress: 'info',
  quoted: 'warn',
  awaitingConfirmation: 'warn',
  quoteRefused: 'muted',
  priceDisputed: 'bad',
  closed: 'ok',
  resolvedByAdmin: 'ok',
  finished: 'ok',
  declinedRepair: 'muted',
  cancelled: 'bad',
}

export function StatusBadge({ status }: { status: RequestStatus }) {
  return <span className={`badge ${tone[status]}`}>{statusLabels[status]}</span>
}
