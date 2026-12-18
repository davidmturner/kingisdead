import { useEffect, useState } from 'react'
import { getGame, watchGame, type GameView } from './api'
import { Log } from './board/Log'
import { MapView } from './board/MapView'
import { Players } from './board/Players'
import { Track } from './board/Track'
import { usePicker } from './Picker'
import { ResultPanel } from './ResultPanel'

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

export function Game({ id }: { id: string }) {
  const { view, setView, error } = useLiveGame(id)
  if (!view) {
    return <main className="loading">{error ?? 'Loading the game…'}</main>
  }
  return <Table view={view} onMoved={setView} error={error} />
}

function status(view: GameView): string {
  if (view.result) {
    const ending = view.result.ending === 'invasion' ? 'France invades.' : 'A new ruler is crowned.'
    const w = view.result.winners
    return `${ending} ${w.length === 1 ? `Seat ${w[0] + 1} wins` : `Seats ${w.map((s) => s + 1).join(' and ')} share the win`}.`
  }
  return view.players[view.toAct].kind === 'human'
    ? `Seat ${view.toAct + 1} to play.`
    : `Seat ${view.toAct + 1}, a computer player, is thinking…`
}

function Table({ view, onMoved, error }: { view: GameView; onMoved: (v: GameView) => void; error: string | null }) {
  const picker = usePicker(view, onMoved)
  return (
    <div className="game">
      <header className="bar">
        <a href="#/" className="home">
          The King Is Dead
        </a>
        <p className="status" aria-live="polite">
          {status(view)}
        </p>
        {error && (
          <p className="error" role="alert">
            {error}
          </p>
        )}
      </header>
      <div className="table">
        <MapView view={view} selectable={picker.selectable} onSelect={picker.selectRegion} />
        <aside className="side">
          <ResultPanel view={view} />
          {picker.panel}
          <Track view={view} />
          <Players view={view} />
          <Log view={view} />
        </aside>
      </div>
    </div>
  )
}
