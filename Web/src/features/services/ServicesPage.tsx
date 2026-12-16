import { useState } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { api } from '../../shared/api/client'
import { useServices } from '../../shared/lib/useServices'

export function ServicesPage() {
  const qc = useQueryClient()
  const svc = useServices()
  const requests = useQuery({ queryKey: ['requests'], queryFn: api.listRequests })
  const techs = useQuery({ queryKey: ['technicians'], queryFn: api.listTechnicians })
  const [name, setName] = useState('')
  const [editing, setEditing] = useState<{ id: string; name: string } | null>(null)
  const refresh = () => qc.invalidateQueries({ queryKey: ['services'] })
  const add = useMutation({ mutationFn: () => api.createService(name), onSuccess: () => { setName(''); return refresh() } })
  const update = useMutation({
    mutationFn: (v: { id: string; name?: string; active?: boolean }) => api.updateService(v.id, { name: v.name, active: v.active }),
    onSuccess: () => { setEditing(null); return refresh() },
  })
  const err = (add.error ?? update.error) as Error | null

  return (
    <>
      <div className="page-head">
        <h1>المهن</h1>
        <p className="muted">أي مهنة تضيفها هنا بتظهر لوحدها في طلب الخدمة وفلاتر الطلبات والتقارير وإضافة الفنيين.</p>
      </div>
      <div className="table-wrap">
        <table className="tbl">
          <thead><tr><th>المهنة</th><th>الطلبات</th><th>الفنيين</th><th>الحالة</th><th /></tr></thead>
          <tbody>
            {svc.all.map((s) => (
              <tr key={s.id}>
                <td>
                  {editing?.id === s.id ? (
                    <span className="row">
                      <input value={editing.name} onChange={(e) => setEditing({ id: s.id, name: e.target.value })} />
                      <button onClick={() => update.mutate({ id: s.id, name: editing.name })}>حفظ</button>
                      <button className="link" onClick={() => setEditing(null)}>إلغاء</button>
                    </span>
                  ) : (
                    <span className="row">
                      <span>{s.label}</span>
                      {s.label !== s.name && <small className="muted">{s.name}</small>}
                    </span>
                  )}
                </td>
                <td>{(requests.data ?? []).filter((r) => r.serviceType === s.id).length}</td>
                <td>{(techs.data ?? []).filter((t) => t.services.includes(s.id)).length}</td>
                <td><span className={`badge ${s.active ? 'ok' : 'muted'}`}>{s.active ? 'مفعّلة' : 'موقوفة'}</span></td>
                <td>
                  <span className="row">
                    <button className="link" onClick={() => setEditing({ id: s.id, name: s.name })}>تعديل الاسم</button>
                    <button className="link" onClick={() => update.mutate({ id: s.id, active: !s.active })}>{s.active ? 'إيقاف' : 'تفعيل'}</button>
                  </span>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <div className="panel form">
        <h3>إضافة مهنة</h3>
        <label>اسم المهنة<input value={name} placeholder="مثال: دهانات" onChange={(e) => setName(e.target.value)} /></label>
        <button disabled={!name.trim() || add.isPending} onClick={() => add.mutate()}>إضافة</button>
        {err && <p className="err">{err.message}</p>}
        <small className="muted">إيقاف مهنة بيخفيها من الطلبات الجديدة بس. الطلبات القديمة بتفضل زي ما هي.</small>
      </div>
    </>
  )
}
