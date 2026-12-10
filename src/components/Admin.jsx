import { useCallback, useEffect, useMemo, useState } from 'react'
import { getAdmin } from '../api.js'

const REFRESH_MS = 15000

function ago(iso, now) {
  if (!iso) return '–'
  const s = Math.max(0, Math.round((now - new Date(iso).getTime()) / 1000))
  if (s < 60) return 'akkurat nå'
  const m = Math.round(s / 60)
  if (m < 60) return `${m} min siden`
  const h = Math.round(m / 60)
  if (h < 24) return `${h} t siden`
  return new Date(iso).toLocaleString('no-NO', { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' })
}

function clock(iso) {
  return iso ? new Date(iso).toLocaleTimeString('no-NO', { hour: '2-digit', minute: '2-digit' }) : '–'
}

function statusOf(h, now) {
  if (h.revealed_seen_at) return { key: 'seen', label: 'Har åpnet gaven 🎁' }
  if (h.solved_at && now >= new Date(h.reveal_at).getTime()) return { key: 'ready', label: 'Klar – ikke åpnet ennå' }
  if (h.solved_at) return { key: 'solved', label: 'Quiz løst – venter på 21:00' }
  if (h.first_activity_at) return { key: 'busy', label: 'Holder på med quizen' }
  return { key: 'idle', label: 'Ikke startet' }
}

export default function Admin({ adminToken }) {
  const [data, setData] = useState(null)
  const [error, setError] = useState(null)
  const [offset, setOffset] = useState(0)
  const [now, setNow] = useState(Date.now())
  const [showTest, setShowTest] = useState(false)

  const load = useCallback(async () => {
    try {
      const d = await getAdmin(adminToken)
      if (d?.error) { setError(d.error); return }
      setOffset(new Date(d.server_now).getTime() - Date.now())
      setData(d)
      setError(null)
    } catch (e) {
      console.error(e)
      setError('network')
    }
  }, [adminToken])

  useEffect(() => {
    load()
    const t = setInterval(load, REFRESH_MS)
    return () => clearInterval(t)
  }, [load])

  useEffect(() => {
    const t = setInterval(() => setNow(Date.now() + offset), 1000)
    return () => clearInterval(t)
  }, [offset])

  const families = useMemo(() => (data?.households ?? []).filter((h) => !h.is_test), [data])
  const tests = useMemo(() => (data?.households ?? []).filter((h) => h.is_test), [data])

  if (error === 'denied') {
    return <div className="card center"><h1>Ingen tilgang</h1><p>Admin-lenken er ikke riktig.</p></div>
  }
  if (!data) {
    return error
      ? <div className="card center"><h1>Får ikke kontakt</h1><button className="btn" onClick={load}>Prøv igjen</button></div>
      : <div className="loader">❄</div>
  }

  const members = families.flatMap((h) => h.members)
  const voted = members.filter((m) => m.destination_id && m.period_id)
  const solved = families.filter((h) => h.solved_at).length
  const seen = families.filter((h) => h.revealed_seen_at).length
  const left = new Date(data.reveal_at).getTime() - now
  const dest = Object.fromEntries((data.destinations ?? []).map((d) => [d.id, d]))
  const per = Object.fromEntries((data.periods ?? []).map((p) => [p.id, p]))

  return (
    <div className="admin fade-in">
      <header className="admin-head">
        <div>
          <p className="eyebrow">Kontrollrom</p>
          <h1>Julegave 2026</h1>
        </div>
        <div className="admin-clock">
          {left > 0 ? <>Avsløring om <b>{fmtLeft(left)}</b></> : <b>Avsløringen er åpen 🎉</b>}
          <span>Oppdateres hvert 15. sekund</span>
        </div>
      </header>

      <div className="stats">
        <Stat n={`${solved}/${families.length}`} label="har løst quizen" />
        <Stat n={`${seen}/${families.length}`} label="har åpnet gaven" />
        <Stat n={`${voted.length}/${members.length}`} label="har stemt" />
      </div>

      <section className="admin-grid">
        {families.map((h) => <FamilyCard key={h.id} h={h} now={now} dest={dest} per={per} />)}
      </section>

      <Results data={data} voted={voted} members={members} />

      {tests.length > 0 && (
        <section className="admin-test">
          <button className="link" onClick={() => setShowTest((v) => !v)}>
            {showTest ? 'Skjul' : 'Vis'} testfamilien
          </button>
          {showTest && tests.map((h) => <FamilyCard key={h.id} h={h} now={now} dest={dest} per={per} />)}
        </section>
      )}
    </div>
  )
}

function fmtLeft(ms) {
  const s = Math.floor(ms / 1000)
  const d = Math.floor(s / 86400)
  const h = Math.floor((s % 86400) / 3600)
  const m = Math.floor((s % 3600) / 60)
  const sec = s % 60
  if (d > 0) return `${d} d ${h} t ${m} min`
  return `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}:${String(sec).padStart(2, '0')}`
}

function Stat({ n, label }) {
  return <div className="stat"><b>{n}</b><span>{label}</span></div>
}

function FamilyCard({ h, now, dest, per }) {
  const st = statusOf(h, now)
  const qs = h.questions ?? []
  const done = qs.filter((q) => q.solved).length
  const stuck = qs.find((q) => !q.solved && q.wrong >= 3)

  return (
    <article className={`card fam fam-${st.key}`}>
      <div className="fam-top">
        <h3>{h.name}</h3>
        <span className={`pill pill-${st.key}`}>{st.label}</span>
      </div>

      <p className="label">Quiz · {done} av {qs.length}</p>
      <div className="qrow">
        {qs.map((q) => (
          <div key={q.position} className={`q ${q.solved ? 'ok' : q.wrong ? 'bad' : ''}`} title={q.prompt}>
            <span>{q.position}</span>
            {q.wrong > 0 && <small>{q.wrong} feil</small>}
          </div>
        ))}
      </div>
      {stuck && (
        <p className="stuck">
          ⚠️ Står fast på spørsmål {stuck.position} ({stuck.wrong} feil): «{stuck.prompt}»
        </p>
      )}

      <dl className="times">
        <div><dt>Startet</dt><dd>{clock(h.first_activity_at)}</dd></div>
        <div><dt>Løst</dt><dd>{clock(h.solved_at)}</dd></div>
        <div><dt>Åpnet gaven</dt><dd>{clock(h.revealed_seen_at)}</dd></div>
        <div><dt>Sist aktiv</dt><dd>{ago(h.last_activity_at, now)}</dd></div>
      </dl>

      <p className="label">Stemmer</p>
      <ul className="votes">
        {(h.members ?? []).map((m) => (
          <li key={m.name}>
            <span className="who-name">{m.is_child ? '🧒' : '🙂'} {m.name}</span>
            {m.destination_id ? (
              <span className="vote">
                {dest[m.destination_id]?.emoji}{' '}
                {m.custom_destination || dest[m.destination_id]?.title}
                {m.period_id && <> · {per[m.period_id]?.label}</>}
              </span>
            ) : <span className="vote none">ikke stemt</span>}
          </li>
        ))}
      </ul>
    </article>
  )
}

function Results({ data, voted, members }) {
  const count = {}
  for (const m of voted) {
    count[m.destination_id] = (count[m.destination_id] || 0) + 1
    count[m.period_id] = (count[m.period_id] || 0) + 1
  }
  const max = Math.max(1, voted.length)
  const custom = members.filter((m) => m.custom_destination)
  const wishes = members.filter((m) => m.wish)

  return (
    <section className="card">
      <h2 className="section-title">Resultat så langt</h2>
      {[{ t: 'Reisemål', items: data.destinations }, { t: 'Tidspunkt', items: data.periods }].map((g) => (
        <div key={g.t} className="bars">
          <p className="label">{g.t}</p>
          {(g.items ?? []).map((it) => (
            <div key={it.id} className="bar-row">
              <span className="bar-label">{it.emoji ? `${it.emoji} ` : ''}{it.title ?? it.label}</span>
              <div className="bar"><div style={{ width: `${((count[it.id] || 0) / max) * 100}%` }} /></div>
              <span className="bar-num">{count[it.id] || 0}</span>
            </div>
          ))}
        </div>
      ))}
      {custom.length > 0 && (
        <>
          <p className="label">Egne forslag</p>
          <ul className="wishes">{custom.map((m) => <li key={m.name}><b>{m.name}:</b> {m.custom_destination}</li>)}</ul>
        </>
      )}
      {wishes.length > 0 && (
        <>
          <p className="label">Ønsker</p>
          <ul className="wishes">{wishes.map((m) => <li key={m.name}><b>{m.name}:</b> {m.wish}</li>)}</ul>
        </>
      )}
    </section>
  )
}
