import { useEffect, useState } from 'react'

function split(ms) {
  const s = Math.max(0, Math.floor(ms / 1000))
  return {
    d: Math.floor(s / 86400),
    h: Math.floor((s % 86400) / 3600),
    m: Math.floor((s % 3600) / 60),
    s: s % 60,
  }
}

const pad = (n) => String(n).padStart(2, '0')

export default function Waiting({ state, clockOffset, onRefresh }) {
  const revealAt = new Date(state.reveal_at).getTime()
  const [now, setNow] = useState(() => Date.now() + clockOffset)

  useEffect(() => {
    const t = setInterval(() => setNow(Date.now() + clockOffset), 1000)
    return () => clearInterval(t)
  }, [clockOffset])

  // Oppdater fremdriften til de andre familiene jevnlig.
  useEffect(() => {
    const t = setInterval(onRefresh, 30000)
    return () => clearInterval(t)
  }, [onRefresh])

  // Når nedtellingen er ferdig: spør serveren (prøv igjen om noen sekunder hvis klokkene er litt ulike).
  const left = revealAt - now
  useEffect(() => {
    if (left > 0) return
    onRefresh()
    const t = setInterval(onRefresh, 4000)
    return () => clearInterval(t)
  }, [left <= 0, onRefresh]) // eslint-disable-line react-hooks/exhaustive-deps

  const { d, h, m, s } = split(left)
  const { solved, total, families } = state.progress

  return (
    <div className="card center fade-in">
      <div className="big-emoji">🔓</div>
      <p className="eyebrow">Quizen er løst!</p>
      <h1>Godt jobbet!</h1>
      <p>Men gaven åpnes ikke før <strong>julaften klokka 21:00</strong>. Kom tilbake hit da.</p>

      {left > 0 ? (
        <div className="countdown" role="timer">
          {d > 0 && <div><b>{d}</b><span>dager</span></div>}
          <div><b>{pad(h)}</b><span>timer</span></div>
          <div><b>{pad(m)}</b><span>min</span></div>
          <div><b>{pad(s)}</b><span>sek</span></div>
        </div>
      ) : (
        <p className="pulse">Åpner …</p>
      )}

      <div className="progress">
        <p className="eyebrow">{solved} av {total} familier har løst quizen</p>
        <ul>
          {families.map((f) => (
            <li key={f.name} className={f.solved ? 'ok' : ''}>
              <span>{f.solved ? '✅' : '⏳'}</span> {f.name}
            </li>
          ))}
        </ul>
      </div>
    </div>
  )
}
