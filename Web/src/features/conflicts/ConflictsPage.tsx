import { useMemo, useState } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { Link } from 'react-router-dom'
import { api } from '../../shared/api/client'
import { egp } from '../../shared/lib/money'
import type { ServiceRequest } from '../../shared/types'
import { StatusBadge } from '../../shared/ui/StatusBadge'

type Tab = 'conflicts' | 'refused' | 'closed'

const tabs: { key: Tab; label: string; hint: string }[] = [
  { key: 'conflicts', label: 'خلافات المبلغ', hint: 'الفني سجّل مبلغ والعميل أكد مبلغ تاني. القرار هنا.' },
  { key: 'refused', label: 'رفضوا السعر', hint: 'العميل رفض التصليح بعد الفحص، والطلب اتقفل بسعر الزيارة.' },
  { key: 'closed', label: 'اتقفلت', hint: 'العميل أكد نفس المبلغ، أو الإدارة حسمت الخلاف.' },
]

/** The gap is shown as words, not a minus sign: the customer confirmed less = a shortfall. */
const deltaText = (r: ServiceRequest) => {
  const d = r.conflictDelta
  if (d === undefined || d === null || d === 0) return '—'
  return d < 0 ? `ناقص ${egp(Math.abs(d))}` : `زيادة ${egp(d)}`
}

export function ConflictsPage() {
  const qc = useQueryClient()
  const [tab, setTab] = useState<Tab>('conflicts')
  const [openId, setOpenId] = useState<string | null>(null)
  const [resolution, setResolution] = useState<'upheld' | 'adjusted'>('upheld')
  const [finalAmount, setFinalAmount] = useState('')
  const [note, setNote] = useState('')

  const requests = useQuery({ queryKey: ['requests'], queryFn: api.listRequests })
  const all = requests.data ?? []

  const conflicts = useMemo(() => all.filter((r) => r.status === 'priceDisputed'), [all])
  const refused = useMemo(() => all.filter((r) => r.status === 'quoteRefused' || r.status === 'declinedRepair'), [all])
  const closed = useMemo(() => all.filter((r) => r.status === 'closed' || r.status === 'resolvedByAdmin'), [all])
  const rows = tab === 'conflicts' ? conflicts : tab === 'refused' ? refused : closed
  const openRow = openId ? all.find((r) => r.id === openId) : undefined

  const resolve = useMutation({
    mutationFn: (r: ServiceRequest) =>
      api.resolveConflict(r.id, resolution, note.trim(), resolution === 'adjusted' ? Number(finalAmount) : undefined),
    onSuccess: () => {
      setOpenId(null)
      setNote('')
      setFinalAmount('')
      qc.invalidateQueries({ queryKey: ['requests'] })
    },
  })

  if (requests.isLoading) return <p className="muted">جاري التحميل...</p>

  return (
    <>
      <div className="page-head">
        <h1>الفلوس والخلافات</h1>
        {conflicts.length > 0 && <span className="badge bad">{conflicts.length} خلاف مستني قرار</span>}
      </div>

      <div className="toolbar">
        {tabs.map((t) => (
          <button key={t.key} className={tab === t.key ? 'tab active' : 'tab'} onClick={() => setTab(t.key)}>
            {t.label} ({t.key === 'conflicts' ? conflicts.length : t.key === 'refused' ? refused.length : closed.length})
          </button>
        ))}
      </div>
      <p className="muted pad">{tabs.find((t) => t.key === tab)?.hint}</p>

      <div className="table-wrap">
        <table className="tbl">
          <thead>
            <tr>
              <th>#</th>
              <th>العميل</th>
              <th>الفني</th>
              <th>{tab === 'refused' ? 'السعر اللي اترفض' : 'سجّله الفني'}</th>
              <th>{tab === 'refused' ? 'سعر الزيارة' : tab === 'conflicts' ? 'أكّد العميل' : 'المبلغ النهائي'}</th>
              <th>{tab === 'conflicts' ? 'الفرق' : 'التقييم'}</th>
              <th>الحالة</th>
              <th />
            </tr>
          </thead>
          <tbody>
            {rows.map((r) => (
              <tr key={r.id} className={tab === 'conflicts' ? 'row-conflict' : undefined}>
                  <td>{r.number ?? r.id.slice(0, 8)}</td>
                  <td>{r.customerName ?? r.customerId}</td>
                  <td>{r.technicianName ?? '—'}</td>
                  <td>{tab === 'refused' ? egp(r.quotedAmount ?? 0) : egp(r.collectedAmount ?? 0)}</td>
                  <td>
                    {tab === 'refused'
                      ? egp(r.visitFee)
                      : tab === 'conflicts'
                        ? egp(r.confirmedAmount ?? 0)
                        : egp(r.finalAmount ?? r.confirmedAmount ?? r.collectedAmount ?? 0)}
                  </td>
                  <td>{tab === 'conflicts' ? deltaText(r) : r.rating ? `${r.rating} ★` : '—'}</td>
                  <td><StatusBadge status={r.status} /></td>
                  <td>
                    <Link to={`/requests/${r.id}`}>تفاصيل</Link>
                    {tab === 'conflicts' && (
                      <button
                        className="link"
                        onClick={() => {
                          setOpenId(r.id)
                          setResolution('upheld')
                          setNote('')
                          setFinalAmount(String(r.confirmedAmount ?? r.collectedAmount ?? 0))
                        }}
                      >
                        حسم الخلاف
                      </button>
                    )}
                  </td>
                </tr>
            ))}
          </tbody>
        </table>
        {rows.length === 0 && <p className="muted pad">مفيش حاجة هنا دلوقتي.</p>}
      </div>
      {openRow && (
        <div className="panel form">
          <strong>حسم خلاف الطلب {openRow.number ?? openRow.id.slice(0, 8)}</strong>
          <p className="muted">
            الفني سجّل {egp(openRow.collectedAmount ?? 0)} · العميل أكد {egp(openRow.confirmedAmount ?? 0)} · {deltaText(openRow)}
          </p>
          <label>القرار
            <select value={resolution} onChange={(e) => setResolution(e.target.value as 'upheld' | 'adjusted')}>
              <option value="upheld">المبلغ اللي سجّله الفني هو الصح</option>
              <option value="adjusted">بمبلغ نهائي تاني</option>
            </select>
          </label>
          {resolution === 'adjusted' && (
            <label>المبلغ النهائي (جنيه)
              <input type="number" value={finalAmount} onChange={(e) => setFinalAmount(e.target.value)} />
            </label>
          )}
          <label>ملاحظة القرار (مطلوبة)
            <textarea rows={3} value={note} onChange={(e) => setNote(e.target.value)} placeholder="مثال: الفني ورّى صورة الفاتورة، والعميل دفع 250 فعلاً." />
          </label>
          {resolve.isError && <p className="bad-msg">{(resolve.error as Error).message}</p>}
          <div className="row-actions">
            <button
              onClick={() => resolve.mutate(openRow)}
              disabled={resolve.isPending || note.trim().length === 0 || (resolution === 'adjusted' && !finalAmount)}
            >
              حفظ القرار
            </button>
            <button className="link" onClick={() => setOpenId(null)}>إلغاء</button>
          </div>
        </div>
      )}
    </>
  )
}
