import { useState } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { Link, useParams } from 'react-router-dom'
import { api } from '../../shared/api/client'
import { collected, egp } from '../../shared/lib/money'
import { useServices } from '../../shared/lib/useServices'
import { Stars } from '../../shared/ui/Stars'
import { StatusBadge } from '../../shared/ui/StatusBadge'

export function RequestDetailsPage() {
  const { id = '' } = useParams()
  const qc = useQueryClient()
  const request = useQuery({ queryKey: ['requests', id], queryFn: () => api.getRequest(id) })
  const techs = useQuery({ queryKey: ['technicians'], queryFn: api.listTechnicians })
  const customers = useQuery({ queryKey: ['customers'], queryFn: api.listCustomers })
  const svc = useServices()
  const [techId, setTechId] = useState('')
  const [arrival, setArrival] = useState('')
  const assign = useMutation({
    mutationFn: () => api.assignRequest(id, techId, arrival),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['requests'] }),
  })

  if (request.isLoading) return <p className="muted">جاري التحميل...</p>
  const r = request.data
  if (!r) return <><p>الطلب مش موجود.</p><Link to="/requests">رجوع للطلبات</Link></>
  const customer = customers.data?.find((c) => c.id === r.customerId)
  const tech = techs.data?.find((t) => t.id === r.technicianId)
  const candidates = (techs.data ?? []).filter((t) => t.active && t.services.includes(r.serviceType))

  return (
    <>
      <p><Link to="/requests">← كل الطلبات</Link></p>
      <div className="page-head">
        <h1>طلب {r.number ?? r.id} <StatusBadge status={r.status} /></h1>
        <p className="muted">{new Date(r.createdAt).toLocaleString('ar-EG-u-nu-latn')}</p>
      </div>
      <div className="grid2">
        <div className="panel">
          <h3>الطلب</h3>
          <dl>
            <dt>الخدمة</dt><dd>{svc.name(r.serviceType)}</dd>
            <dt>المشكلة</dt><dd>{r.details}</dd>
            <dt>العنوان</dt><dd>{r.address}</dd>
            <dt>سعر الزيارة (وقت الإنشاء)</dt><dd>{egp(r.visitFee)}</dd>
            {r.collectedAmount !== undefined && <><dt>المبلغ اللي الفني حصّله</dt><dd>{egp(r.collectedAmount)}</dd></>}
            {r.priceDisputed && <><dt>اعتراض العميل</dt><dd className="bad">العميل اعترض على المبلغ</dd></>}
            {collected(r) > 0 && <><dt>المحصّل</dt><dd>{egp(collected(r))}</dd></>}
          </dl>
        </div>
        <div className="panel">
          <h3>الأطراف</h3>
          <dl>
            <dt>العميل</dt><dd>{customer?.name ?? '-'} {customer && <small className="muted">{customer.phone}</small>}</dd>
            <dt>رقم التواصل</dt><dd dir="ltr" className="start">{r.contactPhone || customer?.phone || '-'}</dd>
            <dt>الفني</dt><dd>{tech ? <>{tech.name} <small className="muted">{tech.phone}</small></> : 'لسه متعيّنش'}</dd>
            {r.expectedArrival && <><dt>الوصول المتوقع</dt><dd>{new Date(r.expectedArrival).toLocaleString('ar-EG-u-nu-latn')}</dd></>}
          </dl>
          {r.rating !== undefined && (
            <div className="review-inline">
              <Stars value={r.rating} size={20} />
              <p className={r.reviewNote ? 'note' : 'note muted'}>{r.reviewNote ?? 'من غير ملاحظات'}</p>
            </div>
          )}
        </div>
      </div>
      {r.status === 'pending' && (
        <div className="panel form">
          <h3>تعيين فني</h3>
          {candidates.length === 0 && <p className="muted">مفيش فني مفعّل لمهنة {svc.name(r.serviceType)}.</p>}
          <label>الفني
            <select value={techId} onChange={(e) => setTechId(e.target.value)}>
              <option value="">اختار فني</option>
              {candidates.map((t) => (
                <option key={t.id} value={t.id}>
                  {t.cities.length > 0 ? `${t.name} (${t.cities.join('، ')})` : t.name}
                </option>
              ))}
            </select>
          </label>
          <label>ميعاد الوصول المتوقع
            <input type="datetime-local" value={arrival} onChange={(e) => setArrival(e.target.value)} />
          </label>
          <button disabled={!techId || !arrival || assign.isPending} onClick={() => assign.mutate()}>تعيين الفني</button>
        </div>
      )}
      {assign.isSuccess && <p className="ok-msg">تم تعيين الفني.</p>}
    </>
  )
}
