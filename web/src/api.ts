// The game server's API. See docs/api.md.

export type Faction = 'Scots' | 'Welsh' | 'English'
export const factions: Faction[] = ['Scots', 'Welsh', 'English']

export type Region =
  | 'Moray'
  | 'Strathclyde'
  | 'Lancaster'
  | 'Northumbria'
  | 'Gwynedd'
  | 'Warwick'
  | 'Essex'
  | 'Devon'

export type Card =
  | 'ScottishSupport'
  | 'WelshSupport'
  | 'EnglishSupport'
  | 'Assemble'
  | 'Negotiate'
  | 'Manoeuvre'
  | 'Outmanoeuvre'

export type Pool = Record<Faction, number>

export type Holder =
  | { kind: 'open' }
  | { kind: 'unstable' }
  | { kind: 'controlled'; faction: Faction }

export type PlayerKind = 'human' | 'random' | 'greedy' | 'mcts'

export interface Player {
  seat: number
  kind: PlayerKind
  court: Pool
  handSize: number
  hand: Card[] | null
  discards: Card[]
  negotiationDiscs: number
}

export interface RegionView {
  region: Region
  holder: Holder
  followers: Pool
}

export interface Space {
  space: number
  region: Region
  faceUp: boolean
  negotiated: boolean
  contested: boolean
}

export interface Result {
  ending: 'invasion' | 'coronation'
  factionRanking: Faction[][]
  winners: number[]
}

export interface GameView {
  id: string
  version: number
  seed: number
  viewer: number | null
  mode: 'basic'
  toAct: number
  ended: 'invasion' | 'coronation' | null
  result: Result | null
  /** How the winner was decided, step by step. Empty until the game ends. */
  explanation: string[]
  players: Player[]
  regions: RegionView[]
  track: Space[]
  supply: Pool
  instabilityDiscsLeft: number
  log: { seat: number | null; text: string }[]
}

export type Step =
  | { step: 'pass' }
  | { step: 'card'; card: Card }
  | { step: 'noEffect' }
  | { step: 'place'; faction: Faction; region: Region }
  | { step: 'spaces'; a: number; b: number }
  | { step: 'disc'; region: Region | null }
  | { step: 'from'; region: Region; factions: Faction[] }
  | { step: 'with'; region: Region; factions: Faction[] }
  | { step: 'summon'; region: Region | null; faction: Faction | null }

export interface Choices {
  options: { step: Step; label: string }[]
  complete: string | null
}

export class ApiError extends Error {
  readonly code: string
  constructor(code: string, message: string) {
    super(message)
    this.code = code
  }
}

async function call<T>(path: string, body?: unknown): Promise<T> {
  const response = await fetch(path, {
    method: body === undefined ? 'GET' : 'POST',
    headers: body === undefined ? {} : { 'Content-Type': 'application/json' },
    body: body === undefined ? undefined : JSON.stringify(body),
  })
  const json = await response.json().catch(() => null)
  if (!response.ok) {
    throw new ApiError(json?.error ?? 'unknown', json?.message ?? `The server answered ${response.status}.`)
  }
  return json as T
}

export const createGame = (players: PlayerKind[], seed?: number) =>
  call<GameView>('/api/games', seed === undefined ? { players } : { players, seed })

export const getGame = (id: string) => call<GameView>(`/api/games/${encodeURIComponent(id)}`)

export const getChoices = (id: string, seat: number, steps: Step[]) =>
  call<Choices>(`/api/games/${encodeURIComponent(id)}/choices`, { seat, steps })

export const makeMove = (id: string, seat: number, steps: Step[]) =>
  call<GameView>(`/api/games/${encodeURIComponent(id)}/moves`, { seat, steps })

/** Open live updates for a game. Returns a function that closes them. */
export function watchGame(id: string, onView: (view: GameView) => void, onClosed: () => void): () => void {
  const scheme = location.protocol === 'https:' ? 'wss' : 'ws'
  const socket = new WebSocket(`${scheme}://${location.host}/api/games/${encodeURIComponent(id)}/live`)
  let closing = false
  socket.onmessage = (event) => onView(JSON.parse(event.data) as GameView)
  socket.onclose = () => {
    if (!closing) onClosed()
  }
  return () => {
    closing = true
    socket.close()
  }
}

export const cardNames: Record<Card, string> = {
  ScottishSupport: 'Scottish Support',
  WelshSupport: 'Welsh Support',
  EnglishSupport: 'English Support',
  Assemble: 'Assemble',
  Negotiate: 'Negotiate',
  Manoeuvre: 'Manoeuvre',
  Outmanoeuvre: 'Outmanoeuvre',
}

export const factionNames: Record<Faction, string> = {
  Scots: 'Scottish',
  Welsh: 'Welsh',
  English: 'English',
}

export const kindNames: Record<PlayerKind, string> = {
  human: 'Human',
  random: 'Computer (random)',
  greedy: 'Computer (quick)',
  mcts: 'Computer (strong)',
}
