# The King Is Dead

A playable digital version of the board game *The King Is Dead* (Second Edition, Osprey Games, 2020). Each seat can be played by a human or by the computer.

This is a fan project for personal play. It is not affiliated with or endorsed by Osprey Games or the designer, Peer Sylvester. To play the real game, buy it from Osprey Games.

## Layout

- `docs/rules.md` — the rules the engine implements, with section numbers that the code cites.
- `docs/architecture-plan.html` — the architecture and delivery plan.
- `engine/` — the rules engine, a pure Haskell library.

## Play in the terminal

```bash
cd engine
cabal run kingisdead -- play human greedy            # you against the greedy computer player
cabal run kingisdead -- play human random greedy     # three players
cabal run kingisdead -- play greedy greedy           # watch two computer players
cabal run kingisdead -- tournament greedy random --games 200
```

Seats are listed in turn order, and each is `human`, `random` or `greedy`. Add `--seed N` to replay a particular game. Only the basic game can be played so far.

## Build and test

Needs GHC 9.12 and cabal 3.14 (for example from [GHCup](https://www.haskell.org/ghcup/)).

```bash
cd engine
cabal build
cabal test --test-show-details=direct
```
