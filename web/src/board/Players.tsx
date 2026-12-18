import { cardNames, cardTexts, factions, kindNames, type GameView } from '../api'

export function Players({ view }: { view: GameView }) {
  return (
    <section className="players" aria-labelledby="players-heading">
      <h2 id="players-heading">Players</h2>
      <ul>
        {view.players.map((p) => {
          const winner = view.result?.winners.includes(p.seat)
          const acting = !view.ended && view.toAct === p.seat
          return (
            <li key={p.seat} className={[acting ? 'acting' : '', winner ? 'winner' : ''].filter(Boolean).join(' ')}>
              <div className="who">
                <strong>Seat {p.seat + 1}</strong> <span className="kind">{kindNames[p.kind]}</span>
                {acting && <span className="badge">to play</span>}
                {winner && <span className="badge">wins</span>}
              </div>
              <div className="court" aria-label="Court">
                {factions.map((f) => (
                  <span key={f} className="court-count">
                    <span className={`token small ${f.toLowerCase()}`} aria-hidden="true" />
                    {p.court[f]}
                    <span className="visually-hidden"> {f}</span>
                  </span>
                ))}
                <span className="discs" title="Negotiation discs left">
                  {p.negotiationDiscs} {p.negotiationDiscs === 1 ? 'disc' : 'discs'}
                </span>
              </div>
              <div className="hand">
                {p.hand
                  ? p.hand.length === 0
                    ? 'No cards left'
                    : p.hand.map((c, i) => (
                        <span key={i} className="card" title={cardTexts[c]}>
                          {cardNames[c]}
                        </span>
                      ))
                  : `${p.handSize} cards`}
              </div>
              {p.discards.length > 0 && <div className="last">Last played {cardNames[p.discards[0]]}</div>}
            </li>
          )
        })}
      </ul>
    </section>
  )
}
