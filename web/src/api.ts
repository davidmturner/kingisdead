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
  | 'Spy'
  | 'Ambush'
  | 'March'
  | 'Plot'
  | 'Aid'
  | 'Influence'
  | 'Dispute'
  | 'Edict'
  | 'Resist'
  | 'Quell'
  | 'Suppress'
  | 'Muster'

export type Pool = Record<Faction, number>

export type Holder =
  | { kind: 'open' }
  | { kind: 'unstable' }
  | { kind: 'controlled'; faction: Faction }

export type PlayerKind = 'human' | 'random' | 'greedy' | 'mcts'

/** The basic game, or the advanced game with cunning action cards. */
export type Mode = 'basic' | 'advanced'

export interface Player {
  seat: number
  kind: PlayerKind
  court: Pool
  handSize: number
  /** Null when hidden from the viewer: other players' hands in the advanced game. */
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
  mode: Mode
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
  | { step: 'return'; faction: Faction; region: Region }
  | { step: 'copy'; card: Card }
  | { step: 'spaces'; a: number; b: number }
  | { step: 'disc'; region: Region | null }
  | { step: 'from'; region: Region; factions: Faction[] }
  | { step: 'with'; region: Region; factions: Faction[] }
  | { step: 'into'; region: Region }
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

export const createGame = (players: PlayerKind[], mode: Mode, seed?: number) =>
  call<GameView>('/api/games', seed === undefined ? { players, mode } : { players, mode, seed })

/** The query string for viewing a game as a seat, or as a spectator. */
const asSeat = (seat: number | null) => (seat === null ? '' : `?seat=${seat}`)

export const getGame = (id: string, seat: number | null = null) =>
  call<GameView>(`/api/games/${encodeURIComponent(id)}${asSeat(seat)}`)

export const getChoices = (id: string, seat: number, steps: Step[]) =>
  call<Choices>(`/api/games/${encodeURIComponent(id)}/choices`, { seat, steps })

export const makeMove = (id: string, seat: number, steps: Step[]) =>
  call<GameView>(`/api/games/${encodeURIComponent(id)}/moves`, { seat, steps })

/** Open live updates for a game. Returns a function that closes them. */
export function watchGame(
  id: string,
  seat: number | null,
  onView: (view: GameView) => void,
  onClosed: () => void,
): () => void {
  const scheme = location.protocol === 'https:' ? 'wss' : 'ws'
  const socket = new WebSocket(`${scheme}://${location.host}/api/games/${encodeURIComponent(id)}/live${asSeat(seat)}`)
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
  Spy: 'Spy',
  Ambush: 'Ambush',
  March: 'March',
  Plot: 'Plot',
  Aid: 'Aid',
  Influence: 'Influence',
  Dispute: 'Dispute',
  Edict: 'Edict',
  Resist: 'Resist',
  Quell: 'Quell',
  Suppress: 'Suppress',
  Muster: 'Muster',
}

/** What each card does, in brief. The full rules are in docs/rules.md, §6 and §7. */
export const cardTexts: Record<Card, string> = {
  ScottishSupport: 'Place two Scottish followers beside a Scottish region, or beside Moray while it has no disc.',
  WelshSupport: 'Place two Welsh followers beside a Welsh region, or beside Gwynedd while it has no disc.',
  EnglishSupport: 'Place two English followers beside an English region, or beside Essex while it has no disc.',
  Assemble: 'Place a Scottish, a Welsh and an English follower, in one region or several.',
  Negotiate: 'Swap two face-up region cards, and put your negotiation disc on one of them.',
  Manoeuvre: 'Swap a follower in one region with a follower in any other region.',
  Outmanoeuvre: 'Swap a follower in one region with two followers in a bordering region.',
  Spy: "Copy the card on top of another player's discard pile.",
  Ambush: 'Place two Scottish followers in a region, then return any one follower from it.',
  March: 'Move two followers from one region to a bordering region.',
  Plot: 'Never played. At a coronation it counts as one follower of your choice, and wins a tie left after both faction tiebreaks.',
  Aid: 'Place two followers of the faction with the most in the supply, in one region.',
  Influence: 'Swap an English follower with two non-English followers in another region.',
  Dispute: 'Swap a Welsh follower with a non-Welsh follower in another region.',
  Edict: 'Swap two Scottish followers with two non-Scottish followers in a bordering region.',
  Resist: 'Place two non-Scottish followers where Scottish Support could place.',
  Quell: 'Where Welsh Support could place: return a Welsh follower, then place any two followers.',
  Suppress: 'Where English Support could place: return an English follower and one more, then place any follower.',
  Muster: 'Where Scottish Support could place: return a Scottish follower, then place any two followers.',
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
