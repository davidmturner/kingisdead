import { describe, expect, it } from 'vitest'
import { regionOf, undoLast } from './Picker'

const chosen = (forced: boolean) => ({ forced })

describe('undoLast', () => {
  it('takes back the last choice', () => {
    expect(undoLast([chosen(false), chosen(false)])).toHaveLength(1)
  })

  it('takes back automatic choices along with the choice before them', () => {
    expect(undoLast([chosen(false), chosen(false), chosen(true), chosen(true)])).toHaveLength(1)
  })

  it('leaves nothing when there is nothing to take back', () => {
    expect(undoLast([])).toEqual([])
    expect(undoLast([chosen(true)])).toEqual([])
  })
})

describe('regionOf', () => {
  it('finds the region an option is about', () => {
    expect(regionOf({ step: 'place', faction: 'Scots', region: 'Moray' })).toBe('Moray')
    expect(regionOf({ step: 'summon', region: null, faction: null })).toBeNull()
    expect(regionOf({ step: 'card', card: 'Assemble' })).toBeNull()
  })
})
