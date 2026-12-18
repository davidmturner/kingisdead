import { describe, expect, it } from 'vitest'
import type { GameView, PlayerKind } from './api'
import { needsHandover, viewerFor } from './handover'

function game(kinds: PlayerKind[], toAct: number, mode: GameView['mode'] = 'advanced'): GameView {
  return {
    mode,
    toAct,
    ended: null,
    players: kinds.map((kind, seat) => ({ seat, kind })),
  } as unknown as GameView
}

describe('sharing the screen', () => {
  it("always shows a lone human's cards", () => {
    expect(viewerFor(game(['mcts', 'human', 'greedy'], 0), null)).toBe(1)
    expect(needsHandover(game(['mcts', 'human'], 1), null)).toBe(false)
  })

  it("hides every hand until the player to act takes the device", () => {
    const view = game(['human', 'mcts', 'human'], 2)
    expect(needsHandover(view, 0)).toBe(true)
    expect(viewerFor(view, 0)).toBe(null)
    expect(needsHandover(view, 2)).toBe(false)
    expect(viewerFor(view, 2)).toBe(2)
  })

  it("hides every hand while a computer plays", () => {
    expect(viewerFor(game(['human', 'mcts', 'human'], 1), 2)).toBe(null)
  })

  it('needs no hand-over in the basic game, where hands are public', () => {
    expect(needsHandover(game(['human', 'human'], 1, 'basic'), 0)).toBe(false)
  })
})
