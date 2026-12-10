import { useCallback, useEffect, useMemo, useState } from 'react'
import { castVote, getReveal } from '../api.js'

const INCLUDED = [
  ['✈️', 'Fly tur–retur'],
  ['🏡', 'Bolig til hele gjengen'],
  ['🚗', 'Leiebil eller transport'],
  ['🍝', 'All mat og drikke'],
  ['🎟️', 'Billetter og aktiviteter'],
  ['🍦', 'Is. Mye is.'],
]

function Gallery({ images, emoji, sort }) {
  const [index, setIndex] = useState(0)
  if (!images?.length) {
    return <div className={`dest-head dest-${sort}`}><span>{emoji}</span></div>
  }
  return (
    <div className="gallery">
      <div
        className="gallery-track"
        onScroll={(e) => {
          const el = e.currentTarget
          setIndex(Math.round(el.scrollLeft / el.clientWidth))
        }}
      >
        {images.map((img, i) => (
          <figure key={img.url} className="gallery-slide">
            <img src={img.url} alt="" loading={i === 0 ? 'eager' : 'lazy'} />
            {img.credit && <figcaption>Foto: {img.credit}</figcaption>}
          </figure>
        ))}
      </div>
      <span className="gallery-emoji">{emoji}</span>
      {images.length > 1 && (
        <div className="gallery-dots">
          {images.map((img, i) => <span key={img.url} className={i === index ? 'on' : ''} />)}
        </div>
      )}
    </div>
  )
}

export default function Reveal({ token }) {
  const [data, setData] = useState(null)
  const [opened, setOpened] = useState(false)
  const [error, setError] = useState(null)

  const load = useCallback(async () => {
    try {
      const r = await getReveal(token)
      if (r?.error) { setError(r.error); return }
      setData(r)
      setError(null)
    } catch (e) {
      console.error(e)
      setError('network')
    }
  }, [token])

  useEffect(() => {
    load()
    const t = setInterval(load, 20000) // se de andres stemmer komme inn
    return () => clearInterval(t)
  }, [load])

  if (error && !data) {
    return (
      <div className="card center">
        <h1>Nesten …</h1>
        <p>Vi fikk ikke åpnet gaven akkurat nå. Prøv igjen om litt.</p>
        <button className="btn" onClick={load}>Prøv igjen</button>
      </div>
    )
  }
  if (!data) return <div className="loader">❄</div>

  const people = data.members.filter((m) => !data.is_test || m.household_id !== data.household_id).length + 2

  if (!opened) {
    return (
      <div className="card center gift-card fade-in">
        <button className="gift" onClick={() => setOpened(true)} aria-label="Åpne gaven">🎁</button>
        <h1>Gaven er klar!</h1>
        <p>Trykk på pakken for å åpne den.</p>
      </div>
    )
  }

  return (
    <div className="reveal fade-in">
      <section className="card center hero">
        <p className="eyebrow">God jul fra mamma og pappa</p>
        <h1 className="headline">Vi skal på tur –<br />hele familien!</h1>
        <p className="lead">
          Alle {people} sammen, store og små, drar på en felles familietur i 2027.
        </p>

        <div className="ai-badge">ALL INCLUSIVE</div>
        <p className="lead">
          <strong>Mamma og pappa betaler alt.</strong> Dere trenger bare å pakke kofferten.
        </p>
        <ul className="included">
          {INCLUDED.map(([icon, text]) => (
            <li key={text}><span>{icon}</span>{text}</li>
          ))}
        </ul>

        <p className="lead">
          Men <strong>hvor</strong> og <strong>når</strong> bestemmer vi sammen. Det er her dere kommer inn.
        </p>
      </section>

      <section>
        <h2 className="section-title">Hvor skal vi?</h2>
        <div className="destinations">
          {data.destinations.map((d) => (
            <article key={d.id} className={`dest ${d.is_custom ? 'dest-custom' : ''}`}>
              <Gallery images={d.images} emoji={d.emoji} sort={d.sort} />
              <div className="dest-body">
                <h3>{d.title}</h3>
                {d.tagline && <p className="tagline">{d.tagline}</p>}
                {d.description && <p>{d.description}</p>}
                {d.transport && <p className="transport">🚗 {d.transport}</p>}
                {d.highlights?.length > 0 && (
                  <ul className="highlights">
                    {d.highlights.map((h) => <li key={h}>{h}</li>)}
                  </ul>
                )}
              </div>
            </article>
          ))}
        </div>
      </section>

      <section>
        <h2 className="section-title">Når?</h2>
        <div className="periods">
          {data.periods.map((p) => (
            <div key={p.id} className="period">
              <b>{p.label}</b>
              {p.detail && <span>{p.detail}</span>}
            </div>
          ))}
        </div>
      </section>

      <VoteSection token={token} data={data} onSaved={load} />
      <Tally data={data} />
    </div>
  )
}

function VoteSection({ token, data, onSaved }) {
  const mine = data.members.filter((m) => m.household_id === data.household_id)
  const closed = !data.is_test && data.votes_close_at && new Date(data.votes_close_at) < new Date()

  return (
    <section>
      <h2 className="section-title">Stem!</h2>
      <p className="muted center-text">
        Alle stemmer hver for seg. Foreldre stemmer for de minste. Dere kan endre stemmen helt til avstemningen stenger.
      </p>
      {closed && <p className="wrong center-text">Avstemningen er stengt.</p>}
      <div className="voters">
        {mine.map((m) => (
          <VoteCard key={m.id} token={token} member={m} data={data} disabled={closed} onSaved={onSaved} />
        ))}
      </div>
    </section>
  )
}

function VoteCard({ token, member, data, disabled, onSaved }) {
  const [dest, setDest] = useState(member.destination_id)
  const [custom, setCustom] = useState(member.custom_destination ?? '')
  const [period, setPeriod] = useState(member.period_id)
  const [wish, setWish] = useState(member.wish ?? '')
  const [status, setStatus] = useState(null)

  const isCustom = data.destinations.find((d) => d.id === dest)?.is_custom
  const dirty =
    dest !== member.destination_id ||
    period !== member.period_id ||
    (wish || '') !== (member.wish || '') ||
    (isCustom && (custom || '') !== (member.custom_destination || ''))
  const hasVoted = Boolean(member.destination_id && member.period_id)
  const complete = dest && period && (!isCustom || custom.trim())

  async function save() {
    setStatus('saving')
    try {
      const r = await castVote(token, member.id, dest, period, wish, isCustom ? custom : null)
      if (r?.error) throw new Error(r.error)
      setStatus('saved')
      await onSaved()
      setTimeout(() => setStatus(null), 2000)
    } catch (e) {
      console.error(e)
      setStatus('error')
    }
  }

  return (
    <div className={`card voter ${hasVoted ? 'voted' : ''}`}>
      <div className="voter-head">
        <h3>{member.is_child ? '🧒' : '🙂'} {member.name}</h3>
        {hasVoted && !dirty && <span className="badge">Har stemt ✓</span>}
      </div>

      <p className="label">Reisemål</p>
      <div className="chips">
        {data.destinations.map((d) => (
          <button key={d.id} className={`chip ${dest === d.id ? 'on' : ''}`} disabled={disabled}
                  onClick={() => setDest(d.id)}>
            {d.emoji} {d.title}
          </button>
        ))}
      </div>
      {isCustom && (
        <input className="input small custom-input" value={custom} disabled={disabled} maxLength={120}
               onChange={(e) => setCustom(e.target.value)} placeholder="Hvor vil du heller?" autoFocus />
      )}

      <p className="label">Tidspunkt</p>
      <div className="chips">
        {data.periods.map((p) => (
          <button key={p.id} className={`chip ${period === p.id ? 'on' : ''}`} disabled={disabled}
                  onClick={() => setPeriod(p.id)}>
            {p.label}
          </button>
        ))}
      </div>

      <p className="label">Ønske til turen (valgfritt)</p>
      <input className="input small" value={wish} disabled={disabled} maxLength={200}
             onChange={(e) => setWish(e.target.value)} placeholder="F.eks. «Bade hver dag!»" />

      <button className="btn btn-gold" disabled={disabled || !complete || !dirty || status === 'saving'}
              onClick={save}>
        {status === 'saving' ? 'Lagrer …' : status === 'saved' ? 'Lagret! 🎉' : hasVoted ? 'Endre stemme' : 'Lagre stemme'}
      </button>
      {status === 'error' && <p className="wrong">Kunne ikke lagre. Prøv igjen.</p>}
    </div>
  )
}

function Tally({ data }) {
  const voted = data.members.filter((m) => m.destination_id && m.period_id)

  const count = useMemo(() => {
    const c = {}
    for (const m of voted) {
      c[m.destination_id] = (c[m.destination_id] || 0) + 1
      c[m.period_id] = (c[m.period_id] || 0) + 1
    }
    return c
  }, [voted])

  const max = Math.max(1, voted.length)
  const suggestions = data.members.filter((m) => m.custom_destination)
  const wishes = data.members.filter((m) => m.wish)

  return (
    <section className="card">
      <h2 className="section-title">Slik står det nå</h2>
      <p className="muted">{voted.length} av {data.members.length} har stemt</p>

      {[{ title: 'Reisemål', items: data.destinations }, { title: 'Tidspunkt', items: data.periods }].map((g) => (
        <div key={g.title} className="bars">
          <p className="label">{g.title}</p>
          {g.items.map((it) => (
            <div key={it.id} className="bar-row">
              <span className="bar-label">{it.emoji ? `${it.emoji} ` : ''}{it.title ?? it.label}</span>
              <div className="bar"><div style={{ width: `${((count[it.id] || 0) / max) * 100}%` }} /></div>
              <span className="bar-num">{count[it.id] || 0}</span>
            </div>
          ))}
        </div>
      ))}

      {suggestions.length > 0 && (
        <>
          <p className="label">Egne forslag</p>
          <ul className="wishes">
            {suggestions.map((m) => <li key={m.id}><b>{m.name}:</b> {m.custom_destination}</li>)}
          </ul>
        </>
      )}

      <p className="label">Hvem har stemt</p>
      <div className="who">
        {data.members.map((m) => (
          <span key={m.id} className={m.destination_id ? 'yes' : ''}>{m.name}</span>
        ))}
      </div>

      {wishes.length > 0 && (
        <>
          <p className="label">Ønsker</p>
          <ul className="wishes">
            {wishes.map((m) => <li key={m.id}><b>{m.name}:</b> {m.wish}</li>)}
          </ul>
        </>
      )}
    </section>
  )
}
