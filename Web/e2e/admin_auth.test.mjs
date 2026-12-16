// Admin auth against the spec (env-seeded admin, forced password change, lockouts).
// Needs the NEW backend. Set ADMIN_EMAIL / ADMIN_PASSWORD to the values given to Admin__Email / Admin__Password.
// Lockout tests burn the account and the IP, so they run last and use a fresh X-Forwarded-For where the backend honours it.
import { test, summary, eq, ok, apiLogin, ADMIN_EMAIL, ADMIN_PASSWORD, API, serveDist, launch, sleep } from './lib.mjs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const NEW_PW = process.env.ADMIN_NEW_PASSWORD ?? ''
if (!NEW_PW) throw new Error('set ADMIN_NEW_PASSWORD (12+ chars, different from the seed password)')
const post = (p, body, token) => fetch(API + p, { method: 'POST', headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) }, body: JSON.stringify(body) })
const call = (m, p, token) => fetch(API + p, { method: m, headers: { Authorization: `Bearer ${token}` } })
const ROUTES = [
  ['GET', '/api/admin/requests'], ['GET', '/api/admin/customers'], ['GET', '/api/admin/technicians'], ['GET', '/api/admin/trades'],
  ['GET', '/api/admin/dashboard'], ['GET', '/api/admin/settings'], ['GET', '/api/admin/settings/visit-fee'],
]

const ONLY = process.env.ONLY // unset = main flow; 'account' or 'ip' = one lockout on a FRESH db
let first
if (!ONLY) await test('env password logs in with mustChangePassword=true and a token', async () => {
  first = await apiLogin(ADMIN_EMAIL, ADMIN_PASSWORD)
  eq(first.status, 200, 'login status')
  eq(first.body.mustChangePassword, true, 'mustChangePassword')
  ok(first.body.accessToken, 'token present')
  ok(!JSON.stringify(first.body).toLowerCase().includes('passwordhash'), 'no hash in response')
})
if (!ONLY) await test('every admin route refuses with 403 password_change_required while the flag is set', async () => {
  for (const [m, p] of ROUTES) {
    const r = await call(m, p, first.body.accessToken)
    eq(r.status, 403, `${m} ${p} status`)
    const j = await r.json().catch(() => ({}))
    eq(j.code, 'password_change_required', `${p} code`)
  }
})
if (!ONLY) await test('GET /api/auth/me still works with the restricted token', async () => {
  eq((await call('GET', '/api/auth/me', first.body.accessToken)).status, 200, 'me')
})
if (!ONLY) await test('change-password rejects a wrong current password', async () => {
  const r = await post('/api/auth/change-password', { currentPassword: 'nope-nope', newPassword: NEW_PW }, first.body.accessToken)
  ok(r.status === 400 || r.status === 401, `status ${r.status}`)
})
if (!ONLY) await test('change flow: env password then 401, new password logs in with mustChangePassword=false and routes open', async () => {
  const r = await post('/api/auth/change-password', { currentPassword: ADMIN_PASSWORD, newPassword: NEW_PW }, first.body.accessToken)
  ok(r.status === 200 || r.status === 204, `change status ${r.status}`)
  eq((await apiLogin(ADMIN_EMAIL, ADMIN_PASSWORD)).status, 401, 'old env password')
  const n = await apiLogin(ADMIN_EMAIL, NEW_PW)
  eq(n.status, 200, 'new login')
  eq(n.body.mustChangePassword, false, 'flag cleared')
  for (const [m, p] of ROUTES) eq((await call(m, p, n.body.accessToken)).status, 200, `${p} after change`)
})
if (!ONLY) await test('wrong password and unknown email return the same 401 message', async () => {
  const a = await apiLogin(ADMIN_EMAIL, 'wrong-wrong-1'); const b = await apiLogin('nobody@nowhere.example', 'wrong-wrong-1')
  eq(a.status, 401, 'wrong pw'); eq(b.status, 401, 'unknown email')
  eq(a.body?.code, 'invalid_credentials', 'wrong pw code'); eq(b.body?.code, 'invalid_credentials', 'unknown email code')
  eq(JSON.stringify(a.body), JSON.stringify(b.body), 'identical body')
})
if (ONLY === 'account') await test('5 wrong passwords lock the account for 15 minutes (429), even with the right password', async () => {
  let last
  for (let i = 0; i < 5; i++) last = await post('/api/auth/login', { email: ADMIN_EMAIL, password: `bad-${i}-xxxx` })
  const r = await apiLogin(ADMIN_EMAIL, ADMIN_PASSWORD)
  eq(r.status, 429, 'locked account with correct password')
  eq(r.body?.code, 'account_locked', 'lock code')
})
if (ONLY === 'ip') await test('10 failed logins from one IP in 15 minutes block the network (429) even with the correct password', async () => {
  // needs a different account than the locked one: use unknown emails so only the IP counter moves
  let n = 0
  for (let i = 0; i < 10; i++) { const r = await post('/api/auth/login', { email: `x${i}@nowhere.example`, password: 'bad-bad-bad' }); if (r.status === 429) break; n++ }
  const r = await apiLogin(ADMIN_EMAIL, ADMIN_PASSWORD)
  eq(r.status, 429, `IP blocked after ${n} failures`)
  eq(r.body?.code, 'network_throttled', 'throttle code')
})
process.exit(summary() ? 1 : 0)
