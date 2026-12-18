import { useEffect, useState, type ReactNode } from 'react'
import { getGame, watchGame, type GameView } from './api'
import { Log } from './board/Log'
import { MapView } from './board/MapView'
import { Players } from './board/Players'
import { Track } from './board/Track'

function useLiveGame(id: string) {
  const [view, setView] = useState<GameView | null>(null)
  const [error, setError] = useState<string | null>(null)
  useEffect(() => {
    let stop = () => {}
    let cancelled = false
    const connect = () => {
      stop = watchGame(
        id,
        (v) => {
          setError(null)
          // Ignore a view older than one already shown.
          setView((old) => (old && old.version > v.version ? old : v))
        },
        () => {
          if (cancelled) return
          setError('Lost touch with the game server. Trying again…')
          setTimeout(() => !cancelled && connect(), 2000)
        },
      )
    }
    getGame(id)
      .then((v) => !cancelled && setView(v))
      .catch((e) => !cancelled && setError(e.message))
    connect()
    return () => {
      cancelled = true
      stop()
    }
  }, [id])
  return { view, setView, error }
}

export function Game({ id, picker }: { id: string; picker?: (view: GameView, update: (v: GameView) => void) => ReactNode }) {
  const { view, setView, error } = useLiveGame(id)
  if (!view) {
    return <main className="loading">{error ?? 'Loading the game…'}</main>
  }
  const acting = view.players[view.toAct]
  return (
    <div className="game">
      <header className="bar">
        <a href="#/" className="home">
          The King Is Dead
        </a>
        <p className="status" aria-live="polite">
          {view.result
            ? `${view.result.ending === 'invasion' ? 'France invades.' : 'A new ruler is crowned.'} ${view.result.winners.length === 1 ? `Seat ${view.result.winners[0] + 1} wins` : `Seats ${view.result.winners.map((w) => w + 1).join(' and ')} share the win`}.`
            : acting.kind === 'human'
              ? `Seat ${view.toAct + 1} to play.`
              : `Seat ${view.toAct + 1}, a computer player, is thinking…`}
        </p>
        {error && (
          <p className="error" role="alert">
            {error}
          </p>
        )}
      </header>
      <div className="table">
        <MapView view={view} />
        <aside className="side">
          <Track view={view} />
          {picker?.(view, setView)}
          <Players view={view} />
          <Log view={view} />
        </aside>
      </div>
    </div>
  )
}
