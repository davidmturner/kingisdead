# The King Is Dead

A playable digital version of the board game *The King Is Dead* (Second Edition, Osprey Games, 2020). Each seat can be played by a human or by the computer.

This is a fan project for personal play. It is not affiliated with or endorsed by Osprey Games or the designer, Peer Sylvester. To play the real game, buy it from Osprey Games.

## Layout

- `docs/rules.md` — the rules the engine implements, with section numbers that the code cites.
- `docs/architecture-plan.html` — the architecture and delivery plan.
- `engine/` — the rules engine, a pure Haskell library.

## Build and test

Needs GHC 9.12 and cabal 3.14 (for example from [GHCup](https://www.haskell.org/ghcup/)).

```bash
cd engine
cabal build
cabal test --test-show-details=direct
```
