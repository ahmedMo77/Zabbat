// Tiny e2e kit: static SPA server + headless Chrome over CDP + API helper + test runner. No dependencies.
import { spawn } from 'node:child_process'
import http from 'node:http'
import fs from 'node:fs'
import path from 'node:path'

export const API = process.env.API_URL ?? 'http://localhost:5080'
export const ADMIN_EMAIL = process.env.ADMIN_EMAIL ?? ''
export const ADMIN_PASSWORD = process.env.ADMIN_PASSWORD ?? ''
export const sleep = (ms) => new Promise((r) => setTimeout(r, ms))

// ---------------------------------------------------------------- runner
const results = []
export async function test(name, fn) {
  const t0 = Date.now()
  try { await fn(); results.push({ name, ok: true }); console.log(`  ok   ${name} (${Date.now() - t0}ms)`) }
  catch (e) { results.push({ name, ok: false, err: e.message }); console.log(`  FAIL ${name}\n       ${String(e.message).split('\n').join('\n       ')}`) }
}
export function summary() {
  const failed = results.filter((r) => !r.ok)
  console.log(`\n${results.length - failed.length} passed, ${failed.length} failed, ${results.length} total`)
  return failed.length
}
export function eq(actual, expected, what) {
  const a = JSON.stringify(actual), b = JSON.stringify(expected)
  if (a !== b) throw new Error(`${what}\n  screen/actual:   ${a}\n  api/expected:    ${b}`)
}
export function ok(cond, what) { if (!cond) throw new Error(what) }

// ---------------------------------------------------------------- api
export async function apiLogin(email = ADMIN_EMAIL, password = ADMIN_PASSWORD) {
  const res = await fetch(API + '/api/auth/login', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ email, password }) })
  const body = await res.json().catch(() => null)
  return { status: res.status, body }
}
export async function adminToken() {
  if (!ADMIN_EMAIL || !ADMIN_PASSWORD) {
    throw new Error('set ADMIN_EMAIL and ADMIN_PASSWORD env vars (a throwaway admin on a local backend)')
  }
  const r = await apiLogin()
  if (r.status !== 200) throw new Error(`admin login failed: ${r.status} ${JSON.stringify(r.body)}`)
  return r.body.accessToken
}
export async function apiCall(token, method, p, body) {
  const res = await fetch(API + p, { method, headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) }, body: body === undefined ? undefined : JSON.stringify(body) })
  const text = await res.text()
  return { status: res.status, body: text ? JSON.parse(text) : null }
}

// ---------------------------------------------------------------- static server
export function serveDist(dir, port) {
  const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.css': 'text/css', '.svg': 'image/svg+xml', '.png': 'image/png', '.ico': 'image/x-icon', '.json': 'application/json' }
  const srv = http.createServer((req, res) => {
    let p = path.join(dir, decodeURIComponent(req.url.split('?')[0]))
    if (!p.startsWith(dir) || !fs.existsSync(p) || fs.statSync(p).isDirectory()) p = path.join(dir, 'index.html')
    res.writeHead(200, { 'Content-Type': types[path.extname(p)] ?? 'application/octet-stream' })
    fs.createReadStream(p).pipe(res)
  })
  return new Promise((r) => srv.listen(port, () => r(srv)))
}

// ---------------------------------------------------------------- browser
export async function launch(base, { token = null, width = 1280, height = 900, port = 9433 } = {}) {
  const chrome = spawn('google-chrome', ['--headless=new', '--no-sandbox', '--disable-gpu', '--disable-dev-shm-usage', `--remote-debugging-port=${port}`, `--user-data-dir=/tmp/e2e-chrome-${port}-${Date.now()}`, `--window-size=${width},${height}`, 'about:blank'], { stdio: 'ignore' })
  let list = null
  for (let i = 0; i < 80; i++) { try { list = await (await fetch(`http://localhost:${port}/json/list`)).json(); if (list.length) break } catch {} await sleep(250) }
  const page = list.find((t) => t.type === 'page')
  const ws = new WebSocket(page.webSocketDebuggerUrl)
  await new Promise((r) => (ws.onopen = r))
  let id = 0; const pending = new Map()
  ws.onmessage = (e) => { const m = JSON.parse(e.data); if (m.id && pending.has(m.id)) { pending.get(m.id)(m); pending.delete(m.id) } }
  const send = (method, params = {}) => new Promise((res, rej) => { const i = ++id; pending.set(i, (m) => (m.error ? rej(new Error(JSON.stringify(m.error))) : res(m.result))); ws.send(JSON.stringify({ id: i, method, params })) })
  await send('Page.enable'); await send('Runtime.enable')
  await send('Emulation.setDeviceMetricsOverride', { width, height, deviceScaleFactor: 1, mobile: false })
  if (token) await send('Page.addScriptToEvaluateOnNewDocument', { source: `localStorage.setItem('zabbat_admin_token', ${JSON.stringify(token)}); sessionStorage.setItem('zabbat_admin_user','e2e')` })
  const b = {
    send,
    async eval(expr) { const r = await send('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true }); if (r.exceptionDetails) throw new Error('eval: ' + (r.exceptionDetails.exception?.description ?? r.exceptionDetails.text)); return r.result.value },
    async goto(p) { await send('Page.navigate', { url: base + p }); await sleep(400) },
    async waitFor(expr, ms = 15000, what = expr) { const t0 = Date.now(); while (Date.now() - t0 < ms) { try { if (await b.eval(expr)) return true } catch {} await sleep(150) } throw new Error('timeout waiting for ' + what) },
    text: () => b.eval('document.body.innerText'),
    async waitText(t, ms) { await b.waitFor(`document.body.innerText.includes(${JSON.stringify(t)})`, ms, `text "${t}"`) },
    /** Every row of the first table: an array of cells. */
    rows: (sel = 'table.tbl') => b.eval(`[...document.querySelectorAll(${JSON.stringify(sel)} + ' tbody tr')].map(tr=>[...tr.children].map(td=>td.innerText.trim()))`),
    async click(label, scope = 'button, a') { const ok = await b.eval(`(()=>{const e=[...document.querySelectorAll(${JSON.stringify(scope)})].find(x=>x.innerText.trim()===${JSON.stringify(label)});if(!e)return false;e.click();return true})()`); if (!ok) throw new Error(`no element "${label}"`) },
    /** Types into an input/textarea in a way React sees. */
    async type(sel, value) { const ok = await b.eval(`(()=>{const e=document.querySelector(${JSON.stringify(sel)});if(!e)return false;const p=e.tagName==='TEXTAREA'?HTMLTextAreaElement.prototype:HTMLInputElement.prototype;Object.getOwnPropertyDescriptor(p,'value').set.call(e,${JSON.stringify(value)});e.dispatchEvent(new Event('input',{bubbles:true}));return true})()`); if (!ok) throw new Error(`no input ${sel}`) },
    async select(sel, value) { const ok = await b.eval(`(()=>{const e=document.querySelector(${JSON.stringify(sel)});if(!e)return false;Object.getOwnPropertyDescriptor(HTMLSelectElement.prototype,'value').set.call(e,${JSON.stringify(value)});e.dispatchEvent(new Event('change',{bubbles:true}));return true})()`); if (!ok) throw new Error(`no select ${sel}`) },
    async shot(file) { const r = await send('Page.captureScreenshot', { format: 'png' }); fs.writeFileSync(file, Buffer.from(r.data, 'base64')) },
    close() { try { ws.close() } catch {} chrome.kill('SIGKILL') },
  }
  return b
}
export const egp = (n) => `${Math.round(n).toLocaleString('en-US')} ج.م`
