import { useEffect, useRef } from 'react'
import type { GameView } from '../api'

export function Log({ view }: { view: GameView }) {
  // Keep the newest entry in sight, scrolling the log alone, not the page.
  const list = useRef<HTMLOListElement>(null)
  useEffect(() => {
    if (list.current) list.current.scrollTop = list.current.scrollHeight
  }, [view.log.length])
  return (
    <section className="log" aria-labelledby="log-heading">
      <h2 id="log-heading">What happened</h2>
      <ol aria-live="polite" ref={list}>
        {view.log.map((e, i) => (
          <li key={i} className={e.seat === null ? 'event' : ''}>
            {e.text}
          </li>
        ))}
      </ol>
    </section>
  )
}
