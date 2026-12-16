import type { ReactNode } from 'react'

export interface Point {
  label: string
  value: number
}

const W = 640
const H = 220
const PAD = { l: 36, r: 22, t: 12, b: 28 }

function niceMax(v: number) {
  if (v <= 5) return 5
  const p = 10 ** Math.floor(Math.log10(v))
  return Math.ceil(v / p) * p
}

function Axis({ max, ticks = 4 }: { max: number; ticks?: number }) {
  return (
    <>
      {Array.from({ length: ticks + 1 }, (_, i) => {
        const v = (max / ticks) * i
        const y = PAD.t + (H - PAD.t - PAD.b) * (1 - i / ticks)
        return (
          <g key={i}>
            <line x1={PAD.l} x2={W - PAD.r} y1={y} y2={y} className="grid" />
            <text x={PAD.l - 6} y={y + 4} textAnchor="end" className="axis">{Math.round(v)}</text>
          </g>
        )
      })}
    </>
  )
}

function xLabels(data: Point[], x: (i: number) => number) {
  const step = Math.max(1, Math.ceil(data.length / 8))
  return data.map((d, i) => (i % step === 0 ? <text key={i} x={x(i)} y={H - 8} textAnchor="middle" className="axis">{d.label}</text> : null))
}

export function BarChart({ data, unit = '' }: { data: Point[]; unit?: string }) {
  const max = niceMax(Math.max(1, ...data.map((d) => d.value)))
  const bw = (W - PAD.l - PAD.r) / data.length
  const x = (i: number) => PAD.l + bw * i + bw / 2
  return (
    <svg viewBox={`0 0 ${W} ${H}`} className="chart" role="img" aria-label="رسم بياني بالأعمدة">
      <Axis max={max} />
      {data.map((d, i) => {
        const h = ((H - PAD.t - PAD.b) * d.value) / max
        return (
          <rect key={i} x={x(i) - Math.max(2, bw * 0.3)} y={H - PAD.b - h} width={Math.max(4, bw * 0.6)} height={h} rx={3} className="bar">
            <title>{`${d.label}: ${d.value}${unit}`}</title>
          </rect>
        )
      })}
      {xLabels(data, x)}
    </svg>
  )
}

export function AreaChart({ data, unit = '' }: { data: Point[]; unit?: string }) {
  const max = niceMax(Math.max(1, ...data.map((d) => d.value)))
  const step = data.length > 1 ? (W - PAD.l - PAD.r) / (data.length - 1) : 0
  const x = (i: number) => PAD.l + step * i
  const y = (v: number) => PAD.t + (H - PAD.t - PAD.b) * (1 - v / max)
  const line = data.map((d, i) => `${i ? 'L' : 'M'}${x(i)},${y(d.value)}`).join(' ')
  const area = `${line} L${x(data.length - 1)},${H - PAD.b} L${x(0)},${H - PAD.b} Z`
  return (
    <svg viewBox={`0 0 ${W} ${H}`} className="chart" role="img" aria-label="رسم بياني خطي">
      <Axis max={max} />
      <path d={area} className="area" />
      <path d={line} className="line" />
      {data.length <= 31 && data.map((d, i) => (
        <circle key={i} cx={x(i)} cy={y(d.value)} r={3} className="dot"><title>{`${d.label}: ${Math.round(d.value)}${unit}`}</title></circle>
      ))}
      {xLabels(data, x)}
    </svg>
  )
}

export function Donut({ data, center }: { data: (Point & { color: string })[]; center?: ReactNode }) {
  const total = data.reduce((s, d) => s + d.value, 0) || 1
  const R = 60
  const C = 2 * Math.PI * R
  let acc = 0
  return (
    <div className="donut">
      <svg viewBox="0 0 160 160" width={160} height={160} role="img" aria-label="رسم دائري">
        <circle cx={80} cy={80} r={R} fill="none" stroke="var(--line)" strokeWidth={22} />
        {data.filter((d) => d.value > 0).map((d) => {
          const len = (d.value / total) * C
          const el = (
            <circle key={d.label} cx={80} cy={80} r={R} fill="none" style={{ stroke: d.color }} strokeWidth={22} strokeDasharray={`${len} ${C - len}`} strokeDashoffset={-acc} transform="rotate(-90 80 80)">
              <title>{`${d.label}: ${d.value}`}</title>
            </circle>
          )
          acc += len
          return el
        })}
        <text x={80} y={86} textAnchor="middle" className="donut-n">{center ?? total}</text>
      </svg>
      <ul className="legend">
        {data.map((d) => (
          <li key={d.label}><i style={{ background: d.color }} />{d.label}<b>{d.value}</b></li>
        ))}
      </ul>
    </div>
  )
}

export function HBars({ data, unit = '' }: { data: Point[]; unit?: string }) {
  const max = Math.max(1, ...data.map((d) => d.value))
  return (
    <div className="hbars">
      {data.map((d) => (
        <div key={d.label} className="hbar">
          <span>{d.label}</span>
          <div className="track"><div style={{ width: `${(d.value / max) * 100}%` }} /></div>
          <b>{d.value.toLocaleString('en-US')}{unit}</b>
        </div>
      ))}
    </div>
  )
}
