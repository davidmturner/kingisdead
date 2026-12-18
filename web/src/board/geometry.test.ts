import { describe, expect, it } from 'vitest'
import { sharedEdges } from './geometry'

// The borders from docs/rules.md, appendix A, as in the engine's Board module.
const rulesBorders = [
  ['Moray', 'Strathclyde'],
  ['Strathclyde', 'Lancaster'],
  ['Strathclyde', 'Northumbria'],
  ['Lancaster', 'Northumbria'],
  ['Lancaster', 'Gwynedd'],
  ['Lancaster', 'Warwick'],
  ['Northumbria', 'Warwick'],
  ['Northumbria', 'Essex'],
  ['Gwynedd', 'Warwick'],
  ['Gwynedd', 'Devon'],
  ['Warwick', 'Essex'],
  ['Warwick', 'Devon'],
  ['Essex', 'Devon'],
]

describe('map', () => {
  it('draws exactly the borders in the rules', () => {
    const drawn = sharedEdges().map((pair) => [...pair].sort().join('–')).sort()
    const rules = rulesBorders.map((pair) => [...pair].sort().join('–')).sort()
    expect(drawn).toEqual(rules)
  })
})
