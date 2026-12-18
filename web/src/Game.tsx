import { useEffect, useState } from 'react'
import { getGame, watchGame, type GameView } from './api'
import { Log } from './board/Log'
import { MapView } from './board/MapView'
import { Players } from './board/Players'
import { Track } from './board/Track'
import { actingHuman, needsHandover, viewerFor } from './handover'
import { usePicker } from './Picker'
import { ResultPanel } from './ResultPanel'

function useLiveGame(id: string, chooseSeat: (view: GameView) => number | null) {
  const [view, setView] = useState<GameView | null>(null)
  const [error, setError] = useState<string | null>(null)
  // Whose view to load. Changing it loads and watches the game afresh.
  const seat = view ? chooseSeat(view) : null
  useEffect(() => {
    let stop = () => {}
    let cancelled = false
    const connect = () => {
      stop = watchGame(
        id,
        seat,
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
    getGame(id, seat)
      .then((v) => !cancelled && setView((old) => (old && old.version > v.version ? old : v)))
      .catch((e) => !cancelled && setError(e.message))
    connect()
    return () => {
      cancelled = true
      stop()
    }
  }, [id, seat])
  return { view, setView, error }
}

export function Game({ id }: { id: string }) {
  // The human seat that last took the device and asked to see their cards.
  const [revealed, setRevealed] = useState<number | null>(null)
  const { view, setView, error } = useLiveGame(id, (v) => viewerFor(v, revealed))
  if (!view) {
    return <main className="loading">{error ?? 'Loading the game…'}</main>
  }
  const viewer = viewerFor(view, revealed)
  // A view loaded for an earlier viewer may still hold their hand: show only
  // the current viewer's, until the game ends and every hand is shown.
  const shown: GameView =
    view.mode === 'advanced' && !view.ended
      ? { ...view, players: view.players.map((p) => (p.seat === viewer ? p : { ...p, hand: null })) }
      : view
  const handover = needsHandover(view, revealed) ? actingHuman(view) : null
  return (
    <Table
      view={shown}
      onMoved={setView}
      error={error}
      handover={handover}
      onTakeOver={() => setRevealed(handover)}
    />
  )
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

interface TableProps {
  view: GameView
  onMoved: (v: GameView) => void
  error: string | null
  /** A seat that must take the device before its cards are shown. */
  handover: number | null
  onTakeOver: () => void
}

function Table({ view, onMoved, error, handover, onTakeOver }: TableProps) {
  const picker = usePicker(view, onMoved, handover === null)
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
          {handover !== null && <Handover seat={handover} onTakeOver={onTakeOver} />}
          {picker.panel}
          <Track view={view} />
          <Players view={view} />
          <Log view={view} />
        </aside>
      </div>
    </div>
  )
}

/** Asks the players to pass the device on, so cards stay secret. */
function Handover({ seat, onTakeOver }: { seat: number; onTakeOver: () => void }) {
  return (
    <section className="handover" aria-labelledby="handover-heading">
      <h2 id="handover-heading">Pass the device to Seat {seat + 1}</h2>
      <p>Their cunning cards are secret. Everyone else should look away while Seat {seat + 1} plays.</p>
      <button type="button" className="primary" onClick={onTakeOver}>
        I am Seat {seat + 1}: show my cards
      </button>
    </section>
  )
}
