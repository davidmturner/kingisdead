-- | Rules engine for The King Is Dead (Second Edition).
--
-- The rules this engine implements are in @docs/rules.md@. Code comments cite
-- its section numbers, such as §4.2.
module KingIsDead
  ( module KingIsDead.Types
  , module KingIsDead.Board
  , module KingIsDead.Setup
  , module KingIsDead.Struggle
  , module KingIsDead.Score
  , module KingIsDead.Effects
  , module KingIsDead.Moves
  , module KingIsDead.Apply
  ) where

import KingIsDead.Apply
import KingIsDead.Effects
import KingIsDead.Moves

import KingIsDead.Board
import KingIsDead.Score
import KingIsDead.Setup
import KingIsDead.Struggle
import KingIsDead.Types
