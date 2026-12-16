import { useState } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { api } from '../../shared/api/client'
import type { Technician } from '../../shared/types'
import { DONE_STATUSES, OPEN_STATUSES } from '../../shared/types'
import { useServices } from '../../shared/lib/useServices'
import { technicianMessage, waLink } from '../../shared/lib/whatsapp'
import { Stars } from '../../shared/ui/Stars'
import { TempPassword } from '../../shared/ui/TempPassword'

const empty = { name: '', phone: '', email: '', nationalId: '', services: [] as string[] }
interface Created { name: string; phone: string; email: string; password: string }

export function TechniciansPage() {
  const qc = useQueryClient()
  const svc = useServices()
  const techs = useQuery({ queryKey: ['technicians'], queryFn: api.listTechnicians })
  const requests = useQuery({ queryKey: ['requests'], queryFn: api.listRequests })
  const [f, setF] = useState(empty)
  const [created, setCreated] = useState<Created | null>(null)
  const [copied, setCopied] = useState(false)
  const [issued, setIssued] = useState<{ name: string; password: string } | null>(null)
  const [test, setTest] = useState({ id: '', pass: '' })
  const [testResult, setTestResult] = useState<{ ok: boolean; message: string } | null>(null)
  const refresh = () => qc.invalidateQueries({ queryKey: ['technicians'] })

  const errors: string[] = []
  if (f.phone && !/^01[0-9]{9}$/.test(f.phone)) errors.push('الموبايل لازم 11 رقم ويبدأ بـ 01')
  if (f.email && !/^\S+@\S+\.\S+$/.test(f.email)) errors.push('الإيميل مش صحيح')
  if (f.nationalId && !/^[0-9]{14}$/.test(f.nationalId)) errors.push('الرقم القومي لازم 14 رقم')
  const ready = f.name.trim() && f.phone && f.email && f.nationalId && f.services.length > 0 && errors.length === 0

  const create = useMutation({
    mutationFn: () => api.createTechnician({ name: f.name.trim(), phone: f.phone, email: f.email.trim(), nationalId: f.nationalId, services: f.services, cities: [] }),
    onSuccess: ({ technician, password }) => {
      setCreated({ name: technician.name, phone: technician.phone, email: technician.email, password })
      setCopied(false)
      setF(empty)
      return refresh()
    },
  })
  const reset = useMutation({
    mutationFn: (v: { id: string; name: string }) => api.resetTechnicianPassword(v.id).then((password) => ({ name: v.name, password })),
    onSuccess: setIssued,
  })
  const toggle = useMutation({ mutationFn: (v: { id: string; active: boolean }) => api.setTechnicianActive(v.id, v.active), onSuccess: refresh })
  const login = useMutation({ mutationFn: () => api.technicianLogin(test.id, test.pass), onSuccess: setTestResult })

  // Job counts come from the loaded request list, but the rating does not: the API returns the
  // technician's own average and how many ratings it covers, over every job, not just this page.
  const stats = (t: Technician) => {
    const mine = (requests.data ?? []).filter((r) => r.technicianId === t.id)
    return {
      jobs: mine.filter((r) => DONE_STATUSES.includes(r.status)).length,
      open: mine.filter((r) => OPEN_STATUSES.includes(r.status)).length,
      rating: t.ratingAverage,
      n: t.ratingsCount,
    }
  }
  const openJobs = (id: string) =>
    (requests.data ?? []).filter((r) => r.technicianId === id && OPEN_STATUSES.includes(r.status)).length
  const onToggle = (id: string, name: string, active: boolean) => {
    const open = openJobs(id)
    if (active && !confirm(`إيقاف ${name}؟ مش هيقدر يعمل login تاني لحد ما تفعّله.${open ? `\nعنده ${open} طلب شغال، عيّنهم لفني تاني.` : ''}`)) return
    toggle.mutate({ id, active: !active })
  }
  const message = created ? technicianMessage(created) : ''
  const wa = created ? waLink(created.phone, message) : null
  // On mobile we open WhatsApp in the same tab (it hands over to the app), and on desktop in a new tab (WhatsApp Web).
  const isPhone = typeof navigator !== 'undefined' && /Android|iPhone|iPad|iPod/i.test(navigator.userAgent)
  const toggleService = (id: string) => setF((p) => ({ ...p, services: p.services.includes(id) ? p.services.filter((x) => x !== id) : [...p.services, id] }))

  return (
    <>
      <div className="page-head">
        <h1>الفنيين</h1>
        <p className="muted">الفني مش بيسجّل بنفسه. الأدمن بس بينشئ الحساب ويبعتله بياناته، والفني بيعمل login بس.</p>
      </div>
      <div className="table-wrap">
        <table className="tbl">
          <thead><tr><th>الاسم</th><th>الموبايل</th><th>الإيميل</th><th>المهن</th><th>مكتمل</th><th>التقييم</th><th>الحالة</th><th /></tr></thead>
          <tbody>
            {(techs.data ?? []).map((t) => {
              const s = stats(t)
              return (
                <tr key={t.id}>
                  <td>{t.name}</td>
                  <td dir="ltr" className="start">{t.phone}</td>
                  <td dir="ltr" className="start">{t.email}</td>
                  <td className="wrap">{t.services.map(svc.name).join('، ')}</td>
                  <td>{s.jobs}</td>
                  <td>
                    {s.n ? (
                      <>
                        <Stars value={s.rating} size={15} /> <span className="muted small">{s.rating.toFixed(1)} · {s.n}</span>
                      </>
                    ) : (
                      <span className="muted small">مفيش تقييمات</span>
                    )}
                  </td>
                  <td><span className={`badge ${t.active ? 'ok' : 'muted'}`}>{t.active ? 'مفعّل' : 'موقوف (مش بيدخل)'}</span></td>
                  <td>
                    <button className="link" onClick={() => onToggle(t.id, t.name, t.active)}>{t.active ? 'إيقاف' : 'تفعيل'}</button>
                    {' · '}
                    <button
                      className="link"
                      disabled={reset.isPending}
                      onClick={() => {
                        if (!confirm(`باسورد جديد لـ ${t.name}؟ الباسورد القديم مش هيفضل شغال.`)) return
                        reset.mutate({ id: t.id, name: t.name })
                      }}
                    >
                      باسورد جديد
                    </button>
                  </td>
                </tr>
              )
            })}
          </tbody>
        </table>
      </div>

      {reset.isError && <p className="muted">{(reset.error as Error).message}</p>}
      {issued && <TempPassword name={issued.name} password={issued.password} kind="technician" onClose={() => setIssued(null)} />}
      {created && (
        <div className="panel secret">
          <h3>تم إنشاء حساب {created.name}</h3>
          <code>{created.password}</code>
          <p className="muted">الباسورد بيظهر هنا مرة واحدة. ابعته للفني على واتسابه. لو ضاع، اضغط «باسورد جديد» جنب اسمه في الجدول تحت.</p>
          <div className="row">
            {wa && (
              <a className="wa" href={wa} {...(isPhone ? {} : { target: '_blank', rel: 'noopener noreferrer' })}>
                ابعت البيانات على واتساب
              </a>
            )}
            <button onClick={() => { void navigator.clipboard?.writeText(message); setCopied(true) }}>{copied ? 'اتنسخت' : 'نسخ الرسالة'}</button>
            <button className="link" onClick={() => setCreated(null)}>إخفاء</button>
          </div>
          <p className="muted small">الزرار بيفتح واتساب على رقم الفني برسالة فيها الإيميل والباسورد. لو مفتحش، انسخ الرسالة وابعتها بنفسك.</p>
        </div>
      )}

      <div className="grid2">
        <div className="panel form wide">
          <h3>إنشاء حساب فني</h3>
          <label>الاسم<input value={f.name} onChange={(e) => setF({ ...f, name: e.target.value })} /></label>
          <div className="cols2">
            <label>الموبايل<input value={f.phone} inputMode="tel" dir="ltr" placeholder="01012345678" onChange={(e) => setF({ ...f, phone: e.target.value.trim() })} /></label>
            <label>الرقم القومي<input value={f.nationalId} inputMode="numeric" dir="ltr" maxLength={14} onChange={(e) => setF({ ...f, nationalId: e.target.value.trim() })} /></label>
          </div>
          <label>الإيميل<input value={f.email} type="email" dir="ltr" onChange={(e) => setF({ ...f, email: e.target.value.trim() })} /></label>
          <div>
            <span>المهنة</span>
            <div className="checks">
              {svc.active.map((s) => (
                <label key={s.id}><input type="checkbox" checked={f.services.includes(s.id)} onChange={() => toggleService(s.id)} />{s.label}</label>
              ))}
            </div>
          </div>
          {errors.map((e) => <p key={e} className="err">{e}</p>)}
          {create.error && <p className="err">{(create.error as Error).message}</p>}
          <button disabled={!ready || create.isPending} onClick={() => create.mutate()}>إنشاء الحساب وتوليد باسورد</button>
          <small className="muted">بيتولّد باسورد عشوائي ليه. مفيش تسجيل ذاتي للفنيين في التطبيق.</small>
        </div>

        <div className="panel form wide">
          <h3>تجربة دخول فني</h3>
          <p className="muted">بيوضّح اللي هيحصل في تطبيق الموبايل: الفني الموقوف مش بيدخل.</p>
          <label>إيميل الفني<input dir="ltr" type="email" value={test.id} onChange={(e) => setTest({ ...test, id: e.target.value })} /></label>
          <label>الباسورد<input dir="ltr" value={test.pass} onChange={(e) => setTest({ ...test, pass: e.target.value })} /></label>
          <button disabled={!test.id || !test.pass || login.isPending} onClick={() => login.mutate()}>تجربة الدخول</button>
          {testResult && <p className={testResult.ok ? 'ok-msg' : 'err'}>{testResult.message}</p>}
        </div>
      </div>
    </>
  )
}
