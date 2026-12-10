import { useEffect, useRef, useState } from 'react'
import { checkAnswer } from '../api.js'

const PRAISE = ['Riktig! 🎉', 'Helt rett! ⭐', 'Strålende! ✨', 'Nissen er imponert! 🎅']

export default function Quiz({ token, state, onProgress }) {
  const questions = state.questions
  const current = questions.find((q) => !q.solved)
  const solvedCount = questions.filter((q) => q.solved).length

  const [answer, setAnswer] = useState('')
  const [wrong, setWrong] = useState(0)
  const [showHint, setShowHint] = useState(false)
  const [shake, setShake] = useState(false)
  const [busy, setBusy] = useState(false)
  const [celebrate, setCelebrate] = useState(null)
  const inputRef = useRef(null)

  // Hent fremdrift jevnlig – flere telefoner i samme familie (f.eks. på to steder) holder seg i takt.
  useEffect(() => {
    const t = setInterval(() => { if (!busy) onProgress() }, 8000)
    return () => clearInterval(t)
  }, [busy, onProgress])

  // Nullstill når vi går videre til neste spørsmål.
  useEffect(() => {
    setAnswer('')
    setWrong(0)
    setShowHint(false)
    inputRef.current?.focus()
  }, [current?.id])

  async function submit(e) {
    e.preventDefault()
    if (!answer.trim() || busy || !current) return
    setBusy(true)
    try {
      const res = await checkAnswer(token, current.id, answer)
      if (res?.correct) {
        setCelebrate(PRAISE[solvedCount % PRAISE.length])
        setTimeout(async () => {
          setCelebrate(null)
          await onProgress()
        }, 1100)
      } else {
        setWrong((w) => w + 1)
        setShake(true)
        setTimeout(() => setShake(false), 500)
      }
    } catch (err) {
      console.error(err)
      alert('Noe gikk galt. Sjekk nettet og prøv igjen.')
    } finally {
      setBusy(false)
    }
  }

  if (!current) return <div className="loader">❄</div>

  return (
    <div className="card fade-in">
      <div className="dots" aria-label={`Spørsmål ${solvedCount + 1} av ${questions.length}`}>
        {questions.map((q) => (
          <span key={q.id} className={`dot ${q.solved ? 'done' : q.id === current.id ? 'now' : ''}`} />
        ))}
      </div>

      <p className="eyebrow">Spørsmål {solvedCount + 1} av {questions.length}</p>

      {celebrate ? (
        <div className="celebrate pop">{celebrate}</div>
      ) : (
        <>
          <h2 className="question">{current.prompt}</h2>

          <form onSubmit={submit} className={shake ? 'shake' : ''}>
            <input
              ref={inputRef}
              className="input"
              value={answer}
              onChange={(e) => setAnswer(e.target.value)}
              placeholder="Skriv svaret her"
              autoComplete="off"
              autoCapitalize="off"
              enterKeyHint="send"
            />
            <button className="btn btn-gold" disabled={busy || !answer.trim()}>
              {busy ? 'Sjekker …' : 'Svar'}
            </button>
          </form>

          {wrong > 0 && <p className="wrong">Ikke helt … prøv igjen! ({wrong} forsøk)</p>}

          {current.hint && (showHint || wrong >= 3) ? (
            <p className="hint">💡 {current.hint}</p>
          ) : current.hint && wrong >= 1 ? (
            <button className="link" onClick={() => setShowHint(true)}>Trenger dere et hint?</button>
          ) : null}
        </>
      )}
    </div>
  )
}
