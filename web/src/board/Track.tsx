import type { GameView } from '../api'

/** The region cards in fighting order. The lowest face-up card is contested next. */
export function Track({ view }: { view: GameView }) {
  return (
    <section className="track" aria-labelledby="track-heading">
      <h2 id="track-heading">Power struggles</h2>
      <ol>
        {view.track.map((s) => (
          <li
            key={s.space}
            className={[s.faceUp ? 'up' : 'down', s.contested ? 'contested' : ''].filter(Boolean).join(' ')}
          >
            <span className="space">{s.space}</span>
            <span className="name">{s.region}</span>
            <span className="note">
              {s.contested ? 'next' : s.faceUp ? '' : 'settled'}
              {s.negotiated && <span className="disc" title="Negotiated: cannot be swapped again" aria-label="negotiated" />}
            </span>
          </li>
        ))}
      </ol>
    </section>
  )
}
