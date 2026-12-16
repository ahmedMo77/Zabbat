import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { api } from '../../shared/api/client'
import { TempPassword } from '../../shared/ui/TempPassword'

export function CustomersPage() {
  const qc = useQueryClient()
  const customers = useQuery({ queryKey: ['customers'], queryFn: api.listCustomers })
  const requests = useQuery({ queryKey: ['requests'], queryFn: api.listRequests })
  const [issued, setIssued] = useState<{ name: string; password: string } | null>(null)
  const reset = useMutation({
    mutationFn: (v: { id: string; name: string }) => api.resetCustomerPassword(v.id).then((password) => ({ name: v.name, password })),
    onSuccess: setIssued,
  })
  const block = useMutation({
    mutationFn: (v: { id: string; blocked: boolean }) => api.setCustomerBlocked(v.id, v.blocked),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['customers'] }),
  })
  return (
    <>
      <div className="page-head"><h1>العملاء</h1></div>
      <div className="table-wrap">
        <table className="tbl">
          <thead><tr><th>الاسم</th><th>الإيميل</th><th>الموبايل</th><th>الطلبات</th><th>الحالة</th><th /></tr></thead>
          <tbody>
            {(customers.data ?? []).map((c) => (
              <tr key={c.id}>
                <td>{c.name}</td>
                <td dir="ltr" className="start">{c.email}</td>
                <td dir="ltr" className="start">{c.phone}</td>
                <td>{(requests.data ?? []).filter((r) => r.customerId === c.id).length}</td>
                <td><span className={`badge ${c.blocked ? 'bad' : 'ok'}`}>{c.blocked ? 'محظور' : 'نشط'}</span></td>
                <td>
                  <button className="link" onClick={() => block.mutate({ id: c.id, blocked: !c.blocked })}>{c.blocked ? 'إلغاء الحظر' : 'حظر'}</button>
                  {' · '}
                  <button
                    className="link"
                    disabled={reset.isPending}
                    onClick={() => {
                      if (!confirm(`باسورد جديد لـ ${c.name}؟ الباسورد القديم مش هيفضل شغال.`)) return
                      reset.mutate({ id: c.id, name: c.name })
                    }}
                  >
                    باسورد جديد
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {reset.isError && <p className="muted">{(reset.error as Error).message}</p>}
      {issued && <TempPassword name={issued.name} password={issued.password} kind="customer" onClose={() => setIssued(null)} />}
    </>
  )
}
