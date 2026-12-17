-- | Rules engine for The King Is Dead (Second Edition).
--
-- The rules this engine implements are in @docs/rules.md@. Code comments cite
-- its section numbers, such as §4.2.
module KingIsDead
  ( module KingIsDead.Types
  , module KingIsDead.Board
  , module KingIsDead.Setup
  ) where

import KingIsDead.Board
import KingIsDead.Setup
import KingIsDead.Types
