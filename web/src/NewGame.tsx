import { useState, type FormEvent } from 'react'
import { createGame, kindNames, type Mode, type PlayerKind } from './api'

const kinds: PlayerKind[] = ['human', 'mcts', 'greedy', 'random']

export function NewGame({ onStarted }: { onStarted: (id: string) => void }) {
  const [players, setPlayers] = useState<PlayerKind[]>(['human', 'mcts', 'mcts'])
  const [mode, setMode] = useState<Mode>('basic')
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)

  const setSeat = (i: number, kind: PlayerKind) => setPlayers(players.map((p, j) => (i === j ? kind : p)))

  async function start(e: FormEvent) {
    e.preventDefault()
    setBusy(true)
    setError(null)
    try {
      const view = await createGame(players, mode)
      onStarted(view.id)
    } catch (err) {
      setError(err instanceof Error ? err.message : String(err))
      setBusy(false)
    }
  }

  return (
    <main className="new-game">
      <h1>The King Is Dead</h1>
      <p className="lede">
        King Arthur is dead. The Scots, the Welsh and the English fight over Britain, and France waits for its chance. Back
        whichever faction will leave you strongest when a new ruler is crowned.
      </p>
      <form onSubmit={start}>
        <fieldset>
          <legend>Who is playing?</legend>
          <p className="hint">Seats play in this order. Seat 1 starts.</p>
          {players.map((p, i) => (
            <div className="seat-row" key={i}>
              <label htmlFor={`seat-${i}`}>Seat {i + 1}</label>
              <select id={`seat-${i}`} value={p} onChange={(e) => setSeat(i, e.target.value as PlayerKind)}>
                {kinds.map((k) => (
                  <option key={k} value={k}>
                    {kindNames[k]}
                  </option>
                ))}
              </select>
              {players.length > 2 && (
                <button type="button" className="quiet" onClick={() => setPlayers(players.filter((_, j) => j !== i))}>
                  Remove
                </button>
              )}
            </div>
          ))}
          {players.length < 4 && (
            <button type="button" className="quiet" onClick={() => setPlayers([...players, 'mcts'])}>
              Add a seat
            </button>
          )}
          {players.length === 4 && <p className="hint">With four players, seats 1 and 3 play against seats 2 and 4.</p>}
        </fieldset>
        <fieldset>
          <legend>Which game?</legend>
          <div className="mode-row">
            <input
              type="radio"
              id="mode-basic"
              name="mode"
              value="basic"
              checked={mode === 'basic'}
              onChange={() => setMode('basic')}
            />
            <label htmlFor="mode-basic">
              Basic
              <span className="hint">Everyone holds the same eight cards, in plain sight.</span>
            </label>
          </div>
          <div className="mode-row">
            <input
              type="radio"
              id="mode-advanced"
              name="mode"
              value="advanced"
              checked={mode === 'advanced'}
              onChange={() => setMode('advanced')}
            />
            <label htmlFor="mode-advanced">
              Advanced
              <span className="hint">
                The Support cards are replaced by three secret cunning cards each. For players who know the game.
              </span>
            </label>
          </div>
        </fieldset>
        <button type="submit" className="primary" disabled={busy}>
          {busy ? 'Starting…' : 'Start the game'}
        </button>
        {error && (
          <p className="error" role="alert">
            {error} Check that the game server is running.
          </p>
        )}
      </form>
    </main>
  )
}
