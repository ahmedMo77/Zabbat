import { useEffect, useState } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { api } from '../../shared/api/client'
import { egp } from '../../shared/lib/money'
import { useServices } from '../../shared/lib/useServices'
import type { VisitFeeBasis, VisitFeeRule } from '../../shared/types'

const rules: Record<VisitFeeRule, string> = {
  add: 'سعر الفحص بيتضاف على سعر التصليح',
  deduct: 'سعر الفحص بيتحسب جوه سعر التصليح (مش زيادة عليه)',
  waive: 'الفحص مجاني، والعميل بيدفع سعر المشكلة بس',
}

const explain: Record<VisitFeeRule, string> = {
  add: 'العميل بيدفع الفحص لوحده + سعر التصليح اللي الفني هيتفق عليه معاه.',
  deduct: 'العميل مش بيدفع الفحص زيادة، سعر التصليح بيشمل الفحص.',
  waive: 'العميل مش بيدفع حاجة على الفحص، وبيدفع سعر المشكلة بس لو اتحلت.',
}

/** All money settings in one place and one save. */
export function SettingsPage() {
  const qc = useQueryClient()
  const svc = useServices()
  const settings = useQuery({ queryKey: ['settings'], queryFn: api.getSettings })
  const visitFee = useQuery({ queryKey: ['visitFee'], queryFn: api.getVisitFeeSettings })

  const [fee, setFee] = useState(0)
  const [rule, setRule] = useState<VisitFeeRule>('add')
  const [note, setNote] = useState('')
  const [basis, setBasis] = useState<VisitFeeBasis>('fixed')
  const [basisAmount, setBasisAmount] = useState(0)
  const [perTrade, setPerTrade] = useState<Record<string, number>>({})

  useEffect(() => {
    if (!settings.data) return
    setFee(settings.data.visitFee)
    setRule(settings.data.visitFeeRule)
    setNote(settings.data.visitFeeNote ?? '')
  }, [settings.data])

  useEffect(() => {
    if (!visitFee.data) return
    setBasis(visitFee.data.mode)
    setBasisAmount(visitFee.data.amount)
    setPerTrade(Object.fromEntries(visitFee.data.perTrade.map((t) => [t.tradeId, t.amount])))
  }, [visitFee.data])

  const save = useMutation({
    mutationFn: async () => {
      await api.saveSettings({ visitFee: fee, visitFeeRule: rule, visitFeeNote: note })
      await api.saveVisitFeeSettings({
        mode: basis,
        amount: basis === 'fixed' ? fee : basisAmount,
        perTrade: svc.all.map((t) => ({ tradeId: t.id, tradeName: t.name, amount: perTrade[t.id] ?? basisAmount })),
      })
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['settings'] })
      qc.invalidateQueries({ queryKey: ['visitFee'] })
    },
  })

  return (
    <>
      <div className="page-head"><h1>سعر الزيارة والفحص</h1></div>
      <div className="panel form">
        <label>سعر الفحص (جنيه)
          <input type="number" value={fee} onChange={(e) => setFee(Number(e.target.value))} />
        </label>
        <label>لو العميل وافق على التصليح، الفحص:
          <select value={rule} onChange={(e) => setRule(e.target.value as VisitFeeRule)}>
            {(Object.keys(rules) as VisitFeeRule[]).map((k) => <option key={k} value={k}>{rules[k]}</option>)}
          </select>
        </label>
        <p className="muted">{explain[rule]}</p>

        <hr />

        <label>أساس سعر الزيارة (اللي بيتحصّل لو العميل رفض التصليح بعد الفحص)
          <select value={basis} onChange={(e) => setBasis(e.target.value as VisitFeeBasis)}>
            <option value="fixed">مبلغ ثابت لكل المهن</option>
            <option value="perTrade">مبلغ لكل مهنة</option>
          </select>
        </label>
        {basis === 'fixed' ? (
          <p className="muted">نفس سعر الفحص اللي فوق ({egp(fee)}).</p>
        ) : (
          <div className="table-wrap">
            <table className="tbl">
              <thead><tr><th>المهنة</th><th>سعر الزيارة (جنيه)</th></tr></thead>
              <tbody>
                {svc.all.map((t) => (
                  <tr key={t.id}>
                    <td>{t.label}</td>
                    <td>
                      <input
                        type="number"
                        value={perTrade[t.id] ?? basisAmount}
                        onChange={(e) => setPerTrade({ ...perTrade, [t.id]: Number(e.target.value) })}
                      />
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
        <p className="muted">الأدمن بس اللي بيحددها، والفني مابيغيّرهاش ومش بيشوف إعداداتها.</p>

        <hr />

        <label>ملاحظة تظهر للعميل في التطبيق (اختياري)
          <textarea rows={3} value={note} onChange={(e) => setNote(e.target.value)} placeholder="مثال: سعر الفحص بيتحسب لوحده، وسعر التصليح بيتحدد بعد ما الفني يشوف المشكلة." />
        </label>
        <button onClick={() => save.mutate()} disabled={save.isPending}>حفظ الإعدادات</button>
        {save.isSuccess && <p className="ok-msg">تم الحفظ.</p>}
        {save.isError && <p className="bad-msg">{(save.error as Error).message}</p>}
        <small className="muted">التغيير بيسري على الطلبات الجديدة بس، والطلبات القديمة بيفضل سعرها اللي اتسجل وقت إنشائها.</small>
      </div>
      <div className="panel">
        <h3>اللي العميل هيشوفه</h3>
        <p><strong>{egp(fee)} فحص</strong> · {rules[rule]}</p>
        <p className="muted">لو رفض التصليح: {egp(basis === 'fixed' ? fee : basisAmount)} زيارة{basis === 'perTrade' ? ' (بتختلف حسب المهنة)' : ''}</p>
        {note.trim() && <p className="note">{note}</p>}
      </div>
    </>
  )
}
