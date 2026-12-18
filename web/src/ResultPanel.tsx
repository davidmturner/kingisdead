import type { GameView } from './api'

/** The end of the game: who won, and how the rules decided it. */
export function ResultPanel({ view }: { view: GameView }) {
  if (!view.result) return null
  const [opening, ...steps] = view.explanation
  return (
    <section className="result" aria-labelledby="result-heading">
      <h2 id="result-heading">{view.result.ending === 'invasion' ? 'France invades' : 'A new ruler is crowned'}</h2>
      {opening && <p className="opening">{opening}</p>}
      {steps.map((line, i) => (
        <p key={i} className={i === steps.length - 1 ? 'verdict' : undefined}>
          {line}
        </p>
      ))}
      <a className="again" href="#/">
        Set up a new game
      </a>
    </section>
  )
}
