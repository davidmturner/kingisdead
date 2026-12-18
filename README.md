# The King Is Dead

A playable digital version of the board game *The King Is Dead* (Second Edition, Osprey Games, 2020). Each seat can be played by a human or by the computer.

This is a fan project for personal play. It is not affiliated with or endorsed by Osprey Games or the designer, Peer Sylvester. To play the real game, buy it from Osprey Games.

## Layout

- `docs/rules.md` — the rules the engine implements, with section numbers that the code cites.
- `docs/architecture-plan.html` — the architecture and delivery plan.
- `engine/` — the rules engine, a pure Haskell library, and the terminal client.
- `server/` — the game server: an HTTP API with live updates over WebSockets. See `docs/api.md`.
- `web/` — the web interface: React and TypeScript, built with Vite.

## Play in the terminal

```bash
cd engine
cabal run kingisdead -- play human mcts              # you against the strongest computer player
cabal run kingisdead -- play human greedy mcts       # three players
cabal run kingisdead -- play mcts greedy             # watch two computer players
cabal run kingisdead -- play human mcts --advanced   # the advanced game, with cunning cards
cabal run kingisdead -- tournament mcts greedy --games 100
```

Seats are listed in turn order. Each is `human` or a computer player:

- `mcts` searches ahead with Monte Carlo tree search. It is the strongest, and takes about a third of a second a move.
- `greedy` picks the move that looks best one step ahead. It is quick.
- `random` picks any legal move.

Add `--advanced` to play the advanced game, with the cunning action cards (§3.1 and §7 of [the rules](docs/rules.md)). Add `--seed N` to replay a particular game. Tournaments rotate who starts, and run games in parallel on every core.

## Play in the browser

Needs Node 24 as well as the Haskell tools below. From the repository root:

```bash
(cd web && npm install && npm run build)
cabal run kingisdead-server        # then open http://localhost:8080
```

The server serves the built interface from `web/dist` (set `WEB_DIR` to use another folder) and listens on port 8080 (set `PORT` to change it). Computer players wait 600 ms before each move so you can follow them; set `COMPUTER_DELAY_MS` to change that. `docs/api.md` describes the server's API.

When starting a game, choose the basic or the advanced game. On a human's turn, build the move one choice at a time: pick a card, then its targets from the list or by clicking a highlighted region on the map, then confirm.

In the advanced game each player's cunning cards are secret. With one human player, the screen shows only their cards. When several people share the screen, it asks them to pass the device on before each person's turn, and shows that person's cards only when they ask. Every hand is shown when the game ends.

### Working on the interface

Run the server as above, then `npm run dev` in `web/` and open http://localhost:5173. The development site reloads as you edit and passes `/api` requests on to the server.

## Build and test

Needs GHC 9.12 and cabal 3.14, for example from [GHCup](https://www.haskell.org/ghcup/). GHCup installs them in `~/.ghcup/bin`; if `cabal` is not found, add that folder to your path, for example in `~/.zshrc`:

```bash
export PATH="$HOME/.ghcup/bin:$PATH"
```

Run these from the repository root.

```bash
cabal build all
cabal test all --test-show-details=direct
```
