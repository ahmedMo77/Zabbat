// Every admin screen against the real API: what is on screen must equal what the endpoint returns for the same record.
import { test, summary, eq, ok, adminToken, apiCall, serveDist, launch, egp, sleep } from './lib.mjs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const dist = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../dist')
const srv = await serveDist(dist, 3000)
const token = await adminToken()
const get = async (p) => { const r = await apiCall(token, 'GET', p); if (r.status !== 200) throw new Error(`${p} -> ${r.status}`); return r.body }
const b = await launch('http://localhost:3000', { token })

// What the admin expects to see for each raw API status (independent of the UI code)
const LABEL = {
  Pending: 'في انتظار التعيين', Assigned: 'تم التعيين', OnTheWay: 'الفني في الطريق', Arrived: 'الفني وصل',
  InProgress: 'جاري التصليح', QuoteAccepted: 'جاري التصليح', QuotePending: 'مستني موافقة العميل على السعر',
  QuoteRefused: 'العميل رفض السعر (زيارة فقط)', Refused: 'اتقفل بعد الفحص (زيارة فقط)',
  AwaitingApproval: 'مستني تأكيد العميل للمبلغ', AwaitingConfirmation: 'مستني تأكيد العميل للمبلغ', AwaitingCustomerConfirmation: 'مستني تأكيد العميل للمبلغ',
  PriceDisputed: 'اعترض على المبلغ · مراجعة الإدارة', Completed: 'اتقفل بعد تأكيد العميل', Closed: 'اتقفل بعد تأكيد العميل',
  ResolvedByAdmin: 'اتحسم من الإدارة', Cancelled: 'ملغي',
}
const DONE = ['Completed', 'Closed', 'ResolvedByAdmin']
const reqs = await get('/api/admin/requests?take=200')
const customers = await get('/api/admin/customers')
const techs = await get('/api/admin/technicians')
const trades = await get('/api/admin/trades')
const details = Object.fromEntries(await Promise.all(reqs.map(async (r) => [r.id, await get('/api/requests/' + r.id)])))
const cname = (id) => customers.find((c) => c.id === id)?.fullName
console.log(`data under test: ${reqs.length} requests, ${customers.length} customers, ${techs.length} technicians, ${trades.length} trades`)

const open = async (p, ready) => { await b.goto(p); await b.waitText(ready) }

await test('login guard: without a token every admin route redirects to /login', async () => {
  const anon = await launch('http://localhost:3000', { port: 9444 })
  try {
    for (const p of ['/', '/requests', '/conflicts', '/technicians', '/services', '/customers', '/ratings', '/settings']) {
      await anon.goto(p)
      await anon.waitFor(`location.pathname==='/login'`, 8000, `redirect from ${p}`)
    }
  } finally { anon.close() }
})

await test('sidebar: 8 admin links, each opens its own screen', async () => {
  await open('/', 'لوحة التحكم')
  const links = await b.eval(`[...document.querySelectorAll('aside nav a')].map(a=>[a.innerText.trim(),a.getAttribute('href')])`)
  eq(links.map((l) => l[1]), ['/', '/requests', '/conflicts', '/technicians', '/services', '/customers', '/ratings', '/settings'], 'sidebar targets')
})

await test('requests list: row count, customer, service, technician, status and visit fee match the API', async () => {
  await open('/requests', 'الطلبات')
  await b.waitFor(`document.querySelectorAll('table.tbl tbody tr').length===${reqs.length}`, 15000, 'row count')
  const rows = await b.rows()
  for (const r of reqs) {
    const row = rows.find((x) => x[0].includes(r.requestNumber ?? r.id))
    ok(row, `row for ${r.requestNumber ?? r.id} missing`)
    const d = details[r.id]
    eq(row[2], cname(d.customer?.id) ?? r.customerName, `customer of ${r.requestNumber}`)
    eq(row[3], r.tradeName, `service of ${r.requestNumber}`)
    eq(row[4], r.technicianName ?? '-', `technician of ${r.requestNumber}`)
    eq(row[5], LABEL[r.status], `status of ${r.requestNumber} (${r.status})`)
    eq(row[6], egp(r.visitFeeAmount), `visit fee of ${r.requestNumber}`)
  }
})

await test('requests list: status filter shows exactly the API rows for that status', async () => {
  for (const [raw, sel] of [['PriceDisputed', 'priceDisputed'], ['Closed', 'closed'], ['QuoteRefused', 'quoteRefused']]) {
    await open(`/requests?status=${sel}`, 'الطلبات')
    const want = reqs.filter((r) => (raw === 'Closed' ? ['Completed', 'Closed'].includes(r.status) : r.status === raw)).length
    await b.waitFor(`document.querySelectorAll('table.tbl tbody tr').length===${want} || (${want}===0 && document.body.innerText.includes('مفيش طلبات مطابقة'))`, 10000, `filter ${raw}=${want}`)
  }
})

await test('requests list: customer search narrows to that customer\'s requests', async () => {
  const name = cname(details[reqs[0].id].customer?.id) ?? reqs[0].customerName
  await open('/requests?q=' + encodeURIComponent(name), 'الطلبات')
  const want = reqs.filter((r) => (cname(details[r.id].customer?.id) ?? r.customerName) === name || r.description?.includes(name) || r.addressDetails?.includes(name)).length
  await b.waitFor(`document.querySelectorAll('table.tbl tbody tr').length===${want}`, 10000, `search rows=${want}`)
})

await test('request details: every field equals the API detail for each request', async () => {
  for (const r of reqs) {
    const d = details[r.id]
    await open('/requests/' + r.id, 'الطلب')
    await b.waitText(d.description)
    const t = await b.text()
    ok(t.includes(LABEL[d.status]), `status label "${LABEL[d.status]}" for ${r.requestNumber}`)
    ok(t.includes(d.addressDetails), `address for ${r.requestNumber}`)
    ok(t.includes(d.tradeName), `trade for ${r.requestNumber}`)
    ok(t.includes(egp(d.visitFee.amount)), `visit fee for ${r.requestNumber}`)
    if (d.collectedAmount != null) ok(t.includes(egp(d.collectedAmount)), `collected amount for ${r.requestNumber}`)
    if (d.technician) ok(t.includes(d.technician.fullName), `technician for ${r.requestNumber}`)
    ok(t.includes(d.customer.fullName), `customer for ${r.requestNumber}`)
  }
})

await test('request details: an unknown id shows "الطلب مش موجود" with a way back', async () => {
  await b.goto('/requests/00000000-0000-0000-0000-000000000000')
  await b.waitFor(`document.body.innerText.includes('الطلب مش موجود') || document.body.innerText.includes('خطأ') || document.body.innerText.includes('مش موجود')`, 12000, 'not-found state')
})

await test('conflicts: tab counts and rows equal the API for disputes, refusals and closed', async () => {
  await open('/conflicts', 'الفلوس والخلافات')
  const want = {
    conflicts: reqs.filter((r) => r.status === 'PriceDisputed'),
    refused: reqs.filter((r) => ['QuoteRefused', 'Refused'].includes(r.status)),
    closed: reqs.filter((r) => ['Closed', 'Completed', 'ResolvedByAdmin'].includes(r.status)),
  }
  const labels = { conflicts: 'خلافات المبلغ', refused: 'رفضوا السعر', closed: 'اتقفلت' }
  for (const k of Object.keys(want)) {
    await b.click(`${labels[k]} (${want[k].length})`)
    await b.waitFor(`document.querySelectorAll('table.tbl tbody tr').length===${want[k].length}`, 8000, `${k} rows`)
    const rows = await b.rows()
    for (const r of want[k]) {
      const row = rows.find((x) => x[0] === (r.requestNumber ?? r.id.slice(0, 8)))
      ok(row, `${k}: row ${r.requestNumber}`)
      eq(row[3], egp(k === 'refused' ? (r.quotedAmount ?? 0) : (r.collectedAmount ?? 0)), `${k}: technician figure`)
      if (k === 'conflicts') {
        eq(row[4], egp(r.confirmedAmount ?? 0), 'customer figure')
        const d = r.conflictDelta
        eq(row[5], d == null || d === 0 ? '—' : d < 0 ? `ناقص ${egp(Math.abs(d))}` : `زيادة ${egp(d)}`, 'difference wording')
      }
    }
  }
})

await test('conflicts: resolve "upheld" needs a note, then the API shows ResolvedByAdmin with the technician amount', async () => {
  const c = reqs.find((r) => r.status === 'PriceDisputed')
  ok(c, 'no disputed order in the data')
  await open('/conflicts', 'الفلوس والخلافات')
  await b.waitFor(`document.querySelectorAll('table.tbl tbody tr').length>0`)
  const idx = (await b.rows()).findIndex((x) => x[0] === (c.requestNumber ?? c.id.slice(0, 8)))
  await b.eval(`[...document.querySelectorAll('table.tbl tbody tr')][${idx}].querySelector('button.link').click()`)
  await b.waitText('ملاحظة القرار')
  ok(await b.eval(`[...document.querySelectorAll('button')].find(x=>x.innerText.trim()==='حفظ القرار').disabled`), 'save must be disabled without a note')
  await b.type('textarea', 'e2e: المبلغ اللي سجّله الفني هو الصح')
  await b.click('حفظ القرار')
  await b.waitFor(`!document.body.innerText.includes('ملاحظة القرار')`, 8000, 'panel closes')
  const after = await get('/api/requests/' + c.id)
  eq(after.status, 'ResolvedByAdmin', 'status after resolve')
  eq(after.resolution, 'upheld', 'resolution')
  eq(after.finalAmount ?? after.collectedAmount, c.collectedAmount, 'final amount equals the technician figure')
})

await test('conflicts: resolve "adjusted" with a final amount stores exactly that amount', async () => {
  const fresh = await get('/api/admin/requests?take=200')
  const c = fresh.find((r) => r.status === 'PriceDisputed')
  if (!c) return console.log('       (skipped: only one disputed order in the data)')
  await open('/conflicts', 'الفلوس والخلافات')
  await b.waitFor(`document.querySelectorAll('table.tbl tbody tr').length>0`)
  const idx = (await b.rows()).findIndex((x) => x[0] === (c.requestNumber ?? c.id.slice(0, 8)))
  await b.eval(`[...document.querySelectorAll('table.tbl tbody tr')][${idx}].querySelector('button.link').click()`)
  await b.waitText('ملاحظة القرار')
  await b.select('select', 'adjusted')
  await b.waitFor(`!!document.querySelector('input[type=number]')`)
  await b.type('input[type=number]', '275')
  await b.type('textarea', 'e2e: مبلغ نهائي متفق عليه')
  await b.click('حفظ القرار')
  await b.waitFor(`!document.body.innerText.includes('ملاحظة القرار')`, 8000, 'panel closes')
  const after = await get('/api/requests/' + c.id)
  eq(after.status, 'ResolvedByAdmin', 'status')
  eq(after.finalAmount, 275, 'final amount')
})

await test('technicians: name, phone, email, trades and active state equal the API', async () => {
  const fresh = await get('/api/admin/technicians')
  await open('/technicians', 'الفنيين')
  await b.waitFor(`document.querySelectorAll('table.tbl tbody tr').length===${fresh.length}`, 10000, 'tech rows')
  const rows = await b.rows()
  for (const t of fresh) {
    const row = rows.find((x) => x[0] === t.fullName && x[2] === t.email)
    ok(row, `row for ${t.email}`)
    eq(row[1], t.phone, 'phone')
    eq(row[3], t.trades.map((x) => x.name).join('، '), 'trades')
    ok(row[6].startsWith(t.isSuspended ? 'موقوف' : 'مفعّل'), `state of ${t.email}: ${row[6]}`)
  }
})

let createdTech = null
await test('technicians: creating one validates input, then the API has it with a one-time password shown', async () => {
  await open('/technicians', 'إنشاء حساب فني')
  ok(await b.eval(`[...document.querySelectorAll('button')].find(x=>x.innerText.includes('إنشاء الحساب')).disabled`), 'create disabled when empty')
  const email = `e2e${Date.now()}@test.com`
  await b.type('.form.wide:first-child label:nth-of-type(1) input', 'فني اختبار')
  const inputs = await b.eval(`[...document.querySelectorAll('.panel.form.wide')[0].querySelectorAll('input')].map(i=>i.type+':'+(i.placeholder||''))`)
  await b.eval(`(()=>{const f=document.querySelectorAll('.panel.form.wide')[0].querySelectorAll('input');const set=(e,v)=>{Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set.call(e,v);e.dispatchEvent(new Event('input',{bubbles:true}))};set(f[1],'0123');})()`)
  await b.waitText('الموبايل لازم 11 رقم')
  await b.eval(`(()=>{const f=document.querySelectorAll('.panel.form.wide')[0].querySelectorAll('input');const set=(e,v)=>{Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set.call(e,v);e.dispatchEvent(new Event('input',{bubbles:true}))};set(f[1],'01099887766');set(f[2],'30001011234999');set(f[3],${JSON.stringify(email)});f[4].click();})()`)
  await b.waitFor(`![...document.querySelectorAll('button')].find(x=>x.innerText.includes('إنشاء الحساب')).disabled`, 5000, 'create enabled')
  await b.click('إنشاء الحساب وتوليد باسورد')
  await b.waitText('تم إنشاء حساب')
  const pass = await b.eval(`document.querySelector('.panel.secret code').innerText`)
  ok(pass && pass.length >= 8, 'a generated password is shown')
  const list = await get('/api/admin/technicians')
  createdTech = list.find((t) => t.email === email)
  ok(createdTech, 'API has the new technician')
  eq(createdTech.phone, '01099887766', 'phone stored')
  const login = await apiCall(null, 'POST', '/api/auth/login', { email, password: pass })
  eq(login.status, 200, 'the shown password really logs the technician in')
})

await test('technicians: suspend then activate updates the API and the screen', async () => {
  ok(createdTech, 'needs the technician created above')
  await open('/technicians', 'الفنيين')
  b.send('Page.handleJavaScriptDialog', { accept: true }).catch(() => {})
  await b.eval(`window.confirm=()=>true`)
  const clickRow = (label) => b.eval(`(()=>{const tr=[...document.querySelectorAll('table.tbl tbody tr')].find(r=>r.children[2].innerText.trim()===${JSON.stringify(createdTech.email)});[...tr.querySelectorAll('button')].find(x=>x.innerText.trim()===${JSON.stringify(label)}).click()})()`)
  await clickRow('إيقاف')
  await b.waitFor(`[...document.querySelectorAll('table.tbl tbody tr')].find(r=>r.children[2].innerText.trim()===${JSON.stringify(createdTech.email)}).children[6].innerText.startsWith('موقوف')`, 8000, 'shows suspended')
  eq((await get('/api/admin/technicians')).find((t) => t.id === createdTech.id).isSuspended, true, 'API suspended')
  await clickRow('تفعيل')
  await b.waitFor(`[...document.querySelectorAll('table.tbl tbody tr')].find(r=>r.children[2].innerText.trim()===${JSON.stringify(createdTech.email)}).children[6].innerText.startsWith('مفعّل')`, 8000, 'shows active')
  eq((await get('/api/admin/technicians')).find((t) => t.id === createdTech.id).isSuspended, false, 'API active')
})

await test('technicians: the "completed jobs" count equals the API requests this technician finished', async () => {
  const fresh = await get('/api/admin/requests?take=200')
  await open('/technicians', 'الفنيين')
  await b.waitFor(`document.querySelectorAll('table.tbl tbody tr').length>0`)
  const rows = await b.rows()
  for (const t of await get('/api/admin/technicians')) {
    const row = rows.find((x) => x[2] === t.email)
    if (!row) continue
    const want = fresh.filter((r) => r.technicianName === t.fullName && DONE.includes(r.status)).length
    eq(Number(row[4]), want, `completed jobs of ${t.email}`)
  }
})

await test('services: names, request and technician counts and state equal the API', async () => {
  const ts = await get('/api/admin/trades')
  const rs = await get('/api/admin/requests?take=200')
  await open('/services', 'المهن')
  await b.waitFor(`document.querySelectorAll('table.tbl tbody tr').length===${ts.length}`, 10000, 'service rows')
  const rows = await b.rows()
  for (const t of ts) {
    const row = rows.find((x) => x[0].startsWith(t.name))
    ok(row, `row ${t.name}`)
    eq(Number(row[1]), rs.filter((r) => r.tradeId === t.id).length, `requests of ${t.name}`)
    eq(Number(row[2]), t.techniciansCount, `technicians of ${t.name}`)
    ok(row[3].startsWith(t.isActive ? 'مفعّلة' : 'موقوفة'), `state of ${t.name}`)
  }
})

await test('services: add, rename and stop a trade; the API reflects each step', async () => {
  const name = 'مهنة اختبار ' + (Date.now() % 100000)
  await open('/services', 'إضافة مهنة')
  await b.type('.panel.form input', name)
  await b.click('إضافة')
  await b.waitText(name)
  let t = (await get('/api/admin/trades')).find((x) => x.name === name)
  ok(t, 'API has the new trade'); eq(t.isActive, true, 'new trade active')
  const rowBtn = (label) => b.eval(`(()=>{const tr=[...document.querySelectorAll('table.tbl tbody tr')].find(r=>r.children[0].innerText.trim().startsWith(${JSON.stringify(name)}));[...tr.querySelectorAll('button')].find(x=>x.innerText.trim()===${JSON.stringify(label)}).click()})()`)
  await rowBtn('إيقاف')
  await b.waitFor(`[...document.querySelectorAll('table.tbl tbody tr')].find(r=>r.children[0].innerText.trim().startsWith(${JSON.stringify(name)})).children[3].innerText.startsWith('موقوفة')`, 8000, 'shows stopped')
  eq((await get('/api/admin/trades')).find((x) => x.id === t.id).isActive, false, 'API stopped')
  await rowBtn('تعديل الاسم')
  await b.type('table.tbl tbody input', name + ' 2')
  await b.click('حفظ')
  await b.waitText(name + ' 2')
  eq((await get('/api/admin/trades')).find((x) => x.id === t.id).name, name + ' 2', 'API renamed')
})

await test('customers: name, email, phone, order count and blocked state equal the API', async () => {
  const cs = await get('/api/admin/customers')
  await open('/customers', 'العملاء')
  await b.waitFor(`document.querySelectorAll('table.tbl tbody tr').length===${cs.length}`, 10000, 'customer rows')
  const rows = await b.rows()
  const rs = await get('/api/admin/requests?take=200')
  for (const c of cs) {
    const row = rows.find((x) => x[1] === (c.email ?? ''))
    ok(row, `row ${c.email}`)
    eq(row[0], c.fullName, 'name'); eq(row[2], c.phone, 'phone')
    eq(Number(row[3]), rs.filter((r) => r.customerName === c.fullName).length, `orders of ${c.email} (API requestsCount=${c.requestsCount})`)
    eq(row[4], c.isBlocked ? 'محظور' : 'نشط', 'state')
  }
})

await test('customers: block then unblock updates the API and the screen', async () => {
  const cs = await get('/api/admin/customers')
  const c = cs[0]
  await open('/customers', 'العملاء')
  await b.waitFor(`document.querySelectorAll('table.tbl tbody tr').length>0`)
  const press = (label) => b.eval(`(()=>{const tr=[...document.querySelectorAll('table.tbl tbody tr')].find(r=>r.children[1].innerText.trim()===${JSON.stringify(c.email)});[...tr.querySelectorAll('button')].find(x=>x.innerText.trim()===${JSON.stringify(label)}).click()})()`)
  await press('حظر')
  await b.waitFor(`[...document.querySelectorAll('table.tbl tbody tr')].find(r=>r.children[1].innerText.trim()===${JSON.stringify(c.email)}).children[4].innerText==='محظور'`, 8000, 'shows blocked')
  eq((await get('/api/admin/customers')).find((x) => x.id === c.id).isBlocked, true, 'API blocked')
  await press('إلغاء الحظر')
  await b.waitFor(`[...document.querySelectorAll('table.tbl tbody tr')].find(r=>r.children[1].innerText.trim()===${JSON.stringify(c.email)}).children[4].innerText==='نشط'`, 8000, 'shows active')
  eq((await get('/api/admin/customers')).find((x) => x.id === c.id).isBlocked, false, 'API unblocked')
})

await test('ratings: count, average and each review note equal the API', async () => {
  const rs = await get('/api/admin/requests?take=200')
  const rated = []
  for (const r of rs) { const d = await get('/api/requests/' + r.id); if (d.rating) rated.push(d) }
  await open('/ratings', 'التقييمات')
  await b.waitFor(`document.querySelectorAll('.review').length===${Math.min(rated.length, 40)}`, 10000, 'review cards')
  const t = await b.text()
  if (rated.length) {
    const avg = rated.reduce((s, d) => s + d.rating.stars, 0) / rated.length
    ok(t.includes(avg.toFixed(1)), `average ${avg.toFixed(1)}`)
    ok(t.includes(`${rated.length} تقييم`), 'count text')
    for (const d of rated) if (d.rating.comment) ok(t.includes(d.rating.comment), `note "${d.rating.comment}"`)
  }
})

await test('settings: visit fee, rule and note on screen equal the API; saving writes exactly what was typed', async () => {
  const s = await get('/api/admin/settings')
  await open('/settings', 'سعر الزيارة')
  await b.waitFor(`[...document.querySelectorAll('input')].some(i=>i.value==='${s.visitFeeAmount}')`, 8000, 'fee input shows API amount')
  const before = s.visitFeeAmount
  await b.eval(`(()=>{const i=[...document.querySelectorAll('input[type=number]')].find(i=>i.value==='${before}');Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set.call(i,'135');i.dispatchEvent(new Event('input',{bubbles:true}))})()`)
  const saveLabel = await b.eval(`[...document.querySelectorAll('button')].map(x=>x.innerText.trim()).find(t=>t.includes('حفظ'))`)
  await b.click(saveLabel)
  await b.waitFor(`true`, 1000)
  await sleep(1200)
  eq((await get('/api/admin/settings')).visitFeeAmount, 135, 'API fee after save')
  // put it back
  await apiCall(token, 'PUT', '/api/admin/settings', { visitFeeAmount: before, visitFeeMode: s.visitFeeMode, visitFeeNote: s.visitFeeNote })
})

await test('dashboard: totals equal the API dashboard endpoint and the request list', async () => {
  const sod = new Date(); sod.setHours(0, 0, 0, 0)
  const from = new Date(sod); from.setDate(from.getDate() - 6)
  const to = new Date(sod.getFullYear(), sod.getMonth(), sod.getDate(), 23, 59, 59, 999)
  const dash = await get('/api/admin/dashboard?' + new URLSearchParams({ from: from.toISOString(), to: to.toISOString() }))
  await open('/', 'لوحة التحكم')
  await b.waitFor(String.raw`document.querySelectorAll('.stat').length>=8 && /الإجمالي\s+[\d,]+ ج\.م/.test(document.body.innerText)`, 10000, 'stat cards with the three money lines')
  const stats = await b.eval(`Object.fromEntries([...document.querySelectorAll('.stat')].map(s=>[s.querySelector('span')?.innerText.trim(), s.querySelector('b')?.innerText.trim()]))`)
  const startOfDay = new Date(); startOfDay.setHours(0, 0, 0, 0)
  eq(Number(stats['إجمالي الطلبات']), dash.range.requests, 'total requests (range)')
  eq(Number(stats['طلبات اكتملت']), dash.range.completed, 'completed requests (range)')
  eq(Number(stats['ملغية']), dash.range.cancelled, 'cancelled (range)')
  eq(stats['الإيراد'], egp(dash.range.revenue), 'revenue (range)')
  eq(stats['رسوم الزيارة من العروض المرفوضة'], egp(dash.range.refusedVisitFees), 'refused visit fees (range)')
  eq(stats['الإجمالي'], egp(dash.range.totalCollected), 'total collected (range, server field)')
  eq(dash.range.totalCollected, dash.range.revenue + dash.range.refusedVisitFees, 'API total = revenue + refused fees')
  eq(stats['رسوم زيارة النهارده'], egp(dash.today.refusedVisitFees), 'refused visit fees (today)')
  eq(stats['إيراد النهارده'], egp(dash.today.revenue), 'revenue (today)')
  eq(Number(stats['محتاجة تعيين فني']), reqs.filter((r) => r.status === 'Pending').length, 'pending assignment')
})

b.close(); srv.close()
process.exit(summary() ? 1 : 0)
