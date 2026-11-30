export default function Intro({ state, onStart }) {
  const n = state.questions.length
  return (
    <div className="card center fade-in">
      <div className="big-emoji">🎄</div>
      <p className="eyebrow">En hemmelig julegave</p>
      <h1>{state.household.greeting || `God jul, ${state.household.name}!`}</h1>
      <p>
        Gaven er låst. For å åpne den må dere svare riktig på <strong>{n} spørsmål</strong>.
        Dere kan prøve så mange ganger dere vil, og det finnes hint hvis dere står fast.
      </p>
      <p className="muted">Tips: Samle hele familien rundt telefonen.</p>
      <button className="btn btn-gold" onClick={onStart}>Start quizen</button>
    </div>
  )
}
