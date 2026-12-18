import { useEffect, useState, type ReactNode } from 'react'
import { cardTexts, getChoices, makeMove, type Choices, type GameView, type Region, type Step } from './api'

/** The region an option is about, so it can be picked on the map. */
export function regionOf(step: Step): Region | null {
  switch (step.step) {
    case 'place':
    case 'return':
    case 'from':
    case 'with':
    case 'into':
      return step.region
    case 'disc':
    case 'summon':
      return step.region
    default:
      return null
  }
}

interface Chosen {
  step: Step
  label: string
  /** Made automatically, because it was the only option. */
  forced: boolean
}

/**
 * Take back the player's last choice, and the automatic choices that
 * followed it. Taking back only an automatic choice would make it again.
 */
export function undoLast<T extends { forced: boolean }>(steps: T[]): T[] {
  let end = steps.length
  while (end > 0 && steps[end - 1].forced) end--
  return steps.slice(0, Math.max(0, end - 1))
}

export interface PickerState {
  /** Regions that can be clicked on the map for the next choice. */
  selectable: Set<Region>
  /** Call when a region is clicked on the map. */
  selectRegion: (region: Region) => void
  panel: ReactNode
}

/**
 * Builds a move one choice at a time. The server lists the options for each
 * choice, so only legal moves can be built. A choice with one option is made
 * at once, and shown in the list of choices so far.
 */
export function usePicker(view: GameView, onMoved: (view: GameView) => void, enabled = true): PickerState {
  const seat = view.toAct
  const myTurn = enabled && !view.ended && view.players[seat]?.kind === 'human'

  // Everything here belongs to one position of the game. Stored state from
  // an earlier position is ignored, so the picker starts again after a move.
  const [stored, setStored] = useState<{ version: number; steps: Chosen[]; region: Region | null }>({
    version: view.version,
    steps: [],
    region: null,
  })
  const current = stored.version === view.version ? stored : { version: view.version, steps: [], region: null }
  const { steps, region } = current
  const update = (change: Partial<typeof current>) => setStored({ ...current, ...change })
  const setSteps = (next: Chosen[]) => update({ steps: next, region: null })
  const setRegion = (r: Region | null) => update({ region: r })

  // Options for the next choice, kept with the choices they follow.
  const key = JSON.stringify([view.id, view.version, steps.map((s) => s.step)])
  const [fetched, setFetched] = useState<{ key: string; choices?: Choices; error?: string } | null>(null)
  const choices = fetched?.key === key ? fetched.choices : undefined
  const fetchError = fetched?.key === key ? fetched.error : undefined
  const [moveError, setMoveError] = useState<{ version: number; message: string } | null>(null)
  const error = fetchError ?? (moveError?.version === view.version ? moveError.message : null)
  const [busy, setBusy] = useState(false)

  useEffect(() => {
    if (!myTurn) return
    let cancelled = false
    getChoices(
      view.id,
      seat,
      steps.map((s) => s.step),
    )
      .then((c) => {
        if (cancelled) return
        if (c.options.length === 1 && c.complete === null) {
          setStored({ version: view.version, steps: [...steps, { ...c.options[0], forced: true }], region: null })
        } else {
          setFetched({ key, choices: c })
        }
      })
      .catch((e) => !cancelled && setFetched({ key, error: e.message }))
    return () => {
      cancelled = true
    }
    // `key` covers the game, the position and the steps.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [myTurn, key])

  const choose = (option: { step: Step; label: string }) => setSteps([...steps, { ...option, forced: false }])

  const options = choices?.options ?? []
  const selectable = new Set(options.map((o) => regionOf(o.step)).filter((r): r is Region => r !== null))

  const selectRegion = (r: Region) => {
    const matching = options.filter((o) => regionOf(o.step) === r)
    if (matching.length === 1) choose(matching[0])
    else setRegion(r)
  }

  async function submit() {
    setBusy(true)
    setMoveError(null)
    try {
      onMoved(
        await makeMove(
          view.id,
          seat,
          steps.map((s) => s.step),
        ),
      )
    } catch (e) {
      setMoveError({ version: view.version, message: e instanceof Error ? e.message : String(e) })
    } finally {
      setBusy(false)
    }
  }

  if (!myTurn) return { selectable: new Set(), selectRegion: () => {}, panel: null }

  const shown = region ? options.filter((o) => regionOf(o.step) === region) : options

  const panel = (
    <section className="picker" aria-labelledby="picker-heading">
      <h2 id="picker-heading">Seat {seat + 1}, your move</h2>
      {steps.length > 0 && (
        <ol className="chosen">
          {steps.map((s, i) => (
            <li key={i} className={s.forced ? 'forced' : undefined}>
              {s.label}
              {s.forced && <span className="visually-hidden"> (the only option)</span>}
            </li>
          ))}
        </ol>
      )}
      {choices?.complete ? (
        <div className="confirm">
          <p>
            Seat {seat + 1} {choices.complete}.
          </p>
          <button type="button" className="primary" onClick={submit} disabled={busy}>
            {busy ? 'Making the move…' : 'Make this move'}
          </button>
        </div>
      ) : choices ? (
        <>
          <p className="prompt">
            {steps.length === 0
              ? 'Play a card or pass.'
              : region
                ? `Choices in ${region}:`
                : selectable.size > 0
                  ? 'Choose below, or click a highlighted region on the map.'
                  : 'Choose one.'}
          </p>
          <div className="options">
            {shown.map((o, i) => (
              <button key={i} type="button" onClick={() => choose(o)}>
                {o.label}
                {o.step.step === 'card' && <span className="card-text">{cardTexts[o.step.card]}</span>}
              </button>
            ))}
          </div>
        </>
      ) : (
        !error && <p className="prompt">Finding your options…</p>
      )}
      {error && (
        <p className="error" role="alert">
          {error}
        </p>
      )}
      <div className="picker-actions">
        {region && (
          <button type="button" className="quiet" onClick={() => setRegion(null)}>
            Show every option
          </button>
        )}
        {steps.length > 0 && (
          <>
            <button type="button" className="quiet" onClick={() => setSteps(undoLast(steps))}>
              Undo last choice
            </button>
            <button type="button" className="quiet" onClick={() => setSteps([])}>
              Start this move again
            </button>
          </>
        )}
      </div>
    </section>
  )
  return { selectable, selectRegion, panel }
}
