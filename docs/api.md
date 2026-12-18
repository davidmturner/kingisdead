# Game server API

The server also serves the built web interface at `/`, when it finds one (see the README). It keeps games in memory. A restart loses them. Every request and response body is JSON.

Seats are numbered from 0 in turn order, and seat 0 starts. Factions, regions and cards use the engine's names: `Scots`, `Welsh`, `English`; `Moray`, `Strathclyde` and so on; `ScottishSupport`, `Assemble` and so on.

There are no accounts yet. Anyone who knows a game's id can make moves for its human seats. This suits playing on one screen, which is the first goal. Playing across devices needs seat tokens, which come later.

## Create a game

`POST /api/games`

```json
{ "players": ["human", "mcts", "greedy"], "mode": "advanced", "seed": 42 }
```

- `players` gives 2 to 4 seats, each `human` or a computer player: `mcts` (strongest, about a third of a second a move), `greedy` (quick) or `random`.
- `seed` is optional. The same seed and the same human moves give the same game.
- `mode` is `basic` (the default) or `advanced`. The advanced game deals each player three secret cunning action cards in place of the three Support cards (§3.1 of [the rules](rules.md)).

The response is `201 Created` with a view of the game (see below). Computer seats start playing at once. Each waits a short time before moving, so people can follow the game. Set the wait with `COMPUTER_DELAY_MS` (default 600).

## View a game

`GET /api/games/:id?seat=n`

`seat` says who is looking. In the basic game every hand is public, so it changes only the `viewer` field. In the advanced game, every hand but the viewer's is hidden (`hand` is `null`) until the game ends. Without `seat`, every hand is hidden. When the game ends, every hand is shown, so a Plot card can be seen.

```jsonc
{
  "id": "caa4af2bd2463d3a",
  "version": 12,                 // moves made so far
  "seed": 3,
  "viewer": 0,
  "mode": "basic",
  "toAct": 1,
  "ended": null,                 // or "invasion" / "coronation"
  "result": null,                // at the end: { "ending", "factionRanking": [["Welsh"], ["Scots"], ["English"]], "winners": [2] }
  "explanation": [],             // at the end: how the winner was decided, as sentences
  "players": [
    { "seat": 0, "kind": "human",
      "court": { "Scots": 1, "Welsh": 0, "English": 2 },
      "handSize": 6, "hand": ["Assemble", "..."],   // null when hidden
      "discards": ["Negotiate", "..."],             // newest first
      "negotiationDiscs": 1 }
  ],
  "regions": [
    { "region": "Moray", "holder": { "kind": "open" }, "followers": { "Scots": 3, "Welsh": 1, "English": 0 } }
    // holder is { "kind": "controlled", "faction": "Scots" } or { "kind": "unstable" }
  ],
  "track": [
    { "space": 1, "region": "Northumbria", "faceUp": true, "negotiated": false, "contested": true }
  ],
  "supply": { "Scots": 3, "Welsh": 5, "English": 4 },
  "instabilityDiscsLeft": 3,
  "log": [ { "seat": 0, "text": "Seat 1 passes." }, { "seat": null, "text": "Power struggle in Moray: Scottish control." } ]
}
```

## Build a move step by step

A move is a list of steps: pass, or a card, then how it resolves, then the summon. The server lists the legal options for the next step, so a client never has to know the rules.

`POST /api/games/:id/choices`

```json
{ "seat": 0, "steps": [ { "step": "card", "card": "ScottishSupport" } ] }
```

```json
{
  "options": [
    { "step": { "step": "place", "faction": "Scots", "region": "Strathclyde" },
      "label": "Place a Scottish follower in Strathclyde" }
  ],
  "complete": null
}
```

When the steps already make a whole move, `options` is empty and `complete` describes the move. Send it to `moves` to make it.

The kinds of step:

| `step` | Fields | Meaning |
|---|---|---|
| `pass` | | Pass |
| `card` | `card` | Play this card |
| `noEffect` | | The card can do nothing |
| `place` | `faction`, `region` | Place one follower from the supply |
| `return` | `faction`, `region` | Return one follower from a region to the supply (Ambush, Quell, Suppress, Muster) |
| `spaces` | `a`, `b` | Swap the region cards in these spaces (Negotiate) |
| `disc` | `region` or `null` | Put the negotiation disc on this region, or none is left |
| `copy` | `card` | Copy this card from the top of another player's discard pile (Spy) |
| `from` | `region`, `factions` | Move these followers out of a region (Manoeuvre, Outmanoeuvre, Influence, Dispute, Edict, March) |
| `with` | `region`, `factions` | …in exchange for these followers from another region |
| `into` | `region` | …into this region (March) |
| `summon` | `region` and `faction`, or both `null` | Summon this follower to your court, or none is left |

## Make a move

`POST /api/games/:id/moves` with the same body as `choices`. The steps must make a complete legal move. The response is the new view.

## Live updates

`WS /api/games/:id/live?seat=n` sends the seat's view at once, then again after every move, including computer moves. `seat` is optional, as for viewing a game.

## Errors

Errors are JSON: `{ "error": "not-your-turn", "message": "It is not that seat's turn." }`.

| Status | `error` | When |
|---|---|---|
| 400 | `bad-request` | The body is not valid JSON for this request |
| 400 | `bad-game` | The game cannot be set up, for example one player |
| 400 | `illegal-steps` | The steps are not legal, or not a complete move |
| 404 | `no-such-game` | No game has that id |
| 409 | `not-your-turn` | It is another seat's turn |
| 409 | `not-a-human-seat` | A computer plays that seat |
| 409 | `game-over` | The game has ended |
