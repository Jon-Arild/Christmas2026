import { useCallback, useEffect, useState } from 'react'
import { getState, resetTest } from './api.js'
import Snow from './components/Snow.jsx'
import Intro from './components/Intro.jsx'
import Quiz from './components/Quiz.jsx'
import Waiting from './components/Waiting.jsx'
import Reveal from './components/Reveal.jsx'
import Admin from './components/Admin.jsx'

const TOKEN_KEY = 'julegave-token'

function readToken() {
  const fromUrl = new URLSearchParams(window.location.search).get('k')
  if (fromUrl) {
    try { localStorage.setItem(TOKEN_KEY, fromUrl) } catch { /* privat modus */ }
    return fromUrl
  }
  try { return localStorage.getItem(TOKEN_KEY) } catch { return null }
}

const ADMIN_TOKEN = new URLSearchParams(window.location.search).get('admin')

export default function App() {
  if (ADMIN_TOKEN) {
    return (
      <>
        <Snow count={20} />
        <main className="shell shell-wide">
          <Admin adminToken={ADMIN_TOKEN} />
        </main>
      </>
    )
  }
  return <FamilyApp />
}

function FamilyApp() {
  const [token] = useState(readToken)
  const [state, setState] = useState(null)
  const [error, setError] = useState(null)
  const [started, setStarted] = useState(false)
  // Forskjellen mellom serverens klokke og telefonens klokke (ms).
  const [clockOffset, setClockOffset] = useState(0)
  // Økes ved nullstilling av testfamilien, så alle skjermer starter på nytt.
  const [runId, setRunId] = useState(0)

  const load = useCallback(async () => {
    if (!token) return
    try {
      const s = await getState(token)
      if (s?.error) { setError(s.error); return }
      setClockOffset(new Date(s.server_now).getTime() - Date.now())
      setState(s)
      setError(null)
    } catch (e) {
      console.error(e)
      setError('network')
    }
  }, [token])

  useEffect(() => { load() }, [load])

  async function restartTest() {
    try {
      await resetTest(token)
      setStarted(false)
      setState(null)
      setRunId((n) => n + 1)
      await load()
    } catch (e) {
      console.error(e)
      alert('Kunne ikke nullstille testen.')
    }
  }

  let screen
  if (!token || error === 'invalid_token') {
    screen = (
      <div className="card center">
        <div className="big-emoji">🎁</div>
        <h1>Hmm …</h1>
        <p>Denne siden åpnes med QR-koden som ligger i julegaven. Skann den med kameraet på telefonen.</p>
      </div>
    )
  } else if (error === 'network' && !state) {
    screen = (
      <div className="card center">
        <h1>Nissen mistet forbindelsen</h1>
        <p>Sjekk nettet og prøv igjen.</p>
        <button className="btn" onClick={load}>Prøv igjen</button>
      </div>
    )
  } else if (!state) {
    screen = <div className="loader" aria-label="Laster">❄</div>
  } else if (!state.solved) {
    const anySolved = state.questions.some((q) => q.solved)
    screen = started || anySolved
      ? <Quiz token={token} state={state} onProgress={load} />
      : <Intro state={state} onStart={() => setStarted(true)} />
  } else if (!state.revealed) {
    screen = <Waiting state={state} clockOffset={clockOffset} onRefresh={load} />
  } else {
    screen = <Reveal token={token} />
  }

  return (
    <>
      <Snow />
      {state?.is_test && (
        <div className="testbar">
          <span>🧪 Testmodus – teller ikke med hos de andre</span>
          <button onClick={restartTest}>Start på nytt</button>
        </div>
      )}
      <main className="shell" key={runId}>{screen}</main>
    </>
  )
}
