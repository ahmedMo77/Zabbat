export type RequestStatus =
  | 'pending'
  | 'assigned'
  | 'onTheWay'
  | 'arrived'
  | 'inProgress'
  | 'quoted'
  | 'awaitingConfirmation'
  | 'finished'
  | 'declinedRepair'
  | 'quoteRefused'
  | 'priceDisputed'
  | 'closed'
  | 'resolvedByAdmin'
  | 'cancelled'

export const statusLabels: Record<RequestStatus, string> = {
  pending: 'في انتظار التعيين',
  assigned: 'تم التعيين',
  onTheWay: 'الفني في الطريق',
  arrived: 'الفني وصل',
  inProgress: 'جاري التصليح',
  quoted: 'مستني موافقة العميل على السعر',
  awaitingConfirmation: 'مستني تأكيد العميل للمبلغ',
  finished: 'تم الانتهاء',
  declinedRepair: 'اتقفل بعد الفحص (زيارة فقط)',
  quoteRefused: 'العميل رفض السعر (زيارة فقط)',
  priceDisputed: 'اعترض على المبلغ · مراجعة الإدارة',
  closed: 'اتقفل بعد تأكيد العميل',
  resolvedByAdmin: 'اتحسم من الإدارة',
  cancelled: 'ملغي',
}

export type VisitFeeRule = 'add' | 'deduct' | 'waive'

export interface ServiceRequest {
  id: string
  /** The request number the admin sees (ZB-...). */
  number?: string
  serviceType: string // id المهنة
  details: string
  address: string
  visitFee: number // snapshot وقت الإنشاء
  visitFeeRule: VisitFeeRule
  status: RequestStatus
  createdAt: string // ISO
  customerId: string
  /** The number the technician calls (one of the customer's numbers or one typed at order time). */
  contactPhone?: string
  technicianId?: string
  expectedArrival?: string
  collectedAmount?: number // المبلغ اللي الفني حصّله من العميل
  priceDisputed?: boolean // العميل اعترض على المبلغ
  rating?: number
  reviewNote?: string
  customerName?: string
  technicianName?: string
  quotedAmount?: number
  confirmedAmount?: number
  conflictDelta?: number
  conflictReason?: string
  finalAmount?: number
  resolution?: string
  repairAmount?: number
  statusLabel?: string
}

export interface Customer {
  id: string
  name: string
  email: string
  phone: string
  blocked: boolean
}

/** A trade (service). The admin adds and edits them, and every screen reads from this list. */
export interface Service {
  id: string
  /** The raw name from the API (English for the seeded trades). */
  name: string
  /** The trade's icon key from the API: bolt / water / carpenter / ac. */
  iconKey?: string
  /** What the admin sees: Arabic for known trades, otherwise the raw name. */
  label: string
  active: boolean // لو false: مش بتظهر في طلب جديد ولا إضافة فني، والطلبات القديمة بتفضل
}

export const OPEN_STATUSES: RequestStatus[] = ['assigned', 'onTheWay', 'arrived', 'inProgress', 'quoted', 'awaitingConfirmation', 'priceDisputed']

/** A request closed with an amount: the customer confirmed, or the admin settled it. */
export const DONE_STATUSES: RequestStatus[] = ['finished', 'closed', 'resolvedByAdmin']
/** Closed at the visit fee only. */
export const VISIT_ONLY_STATUSES: RequestStatus[] = ['declinedRepair', 'quoteRefused']

export interface Technician {
  id: string
  name: string
  phone: string
  email: string
  nationalId: string
  services: string[] // ids المهن
  cities: string[]
  active: boolean
  /** The API's own average over every rated job, not an average of the requests on this page. */
  ratingAverage: number
  /** How many ratings that average is made of. */
  ratingsCount: number
}

export interface Settings {
  visitFee: number
  visitFeeRule: VisitFeeRule
  /** An optional note shown to the customer with the inspection fee in the app. */
  visitFeeNote: string
}


/** The basis for the visit fee: a flat amount, or an amount per trade. */
export type VisitFeeBasis = 'fixed' | 'perTrade'

export interface TradeVisitFee {
  tradeId: string
  tradeName: string
  amount: number
}

export interface VisitFeeSettings {
  mode: VisitFeeBasis
  amount: number
  perTrade: TradeVisitFee[]
}
