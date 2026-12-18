// Sharing one screen when hands are secret (the advanced game).

import type { GameView } from './api'

/** The human seats of a game. */
export const humans = (view: GameView) => view.players.filter((p) => p.kind === 'human').map((p) => p.seat)

/** The human seat to play now, if any. */
export function actingHuman(view: GameView): number | null {
  return !view.ended && view.players[view.toAct]?.kind === 'human' ? view.toAct : null
}

/**
 * Whether a "pass the device" screen should hide the next player's cards. Only
 * in the advanced game, where hands are secret, and only with several people
 * sharing the screen.
 */
export function needsHandover(view: GameView, revealed: number | null): boolean {
  const acting = actingHuman(view)
  return view.mode === 'advanced' && humans(view).length > 1 && acting !== null && revealed !== acting
}

/**
 * Whose cards the screen may show. With one human, theirs. With several, the
 * player to act, once they have taken the device. Otherwise no one's.
 */
export function viewerFor(view: GameView, revealed: number | null): number | null {
  const people = humans(view)
  if (people.length === 1) return people[0]
  const acting = actingHuman(view)
  return acting !== null && acting === revealed ? acting : null
}
