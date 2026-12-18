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
  , module KingIsDead.Explain
  , module KingIsDead.Hidden
  , module KingIsDead.Moves
  , module KingIsDead.Apply
  , module KingIsDead.Choices
  , module KingIsDead.Describe
  , module KingIsDead.AI.Bot
  , module KingIsDead.AI.Evaluate
  , module KingIsDead.AI.Greedy
  , module KingIsDead.AI.Mcts
  , module KingIsDead.AI.Random
  ) where

import KingIsDead.AI.Bot
import KingIsDead.AI.Evaluate
import KingIsDead.AI.Greedy
import KingIsDead.AI.Mcts
import KingIsDead.AI.Random

import KingIsDead.Apply
import KingIsDead.Choices
import KingIsDead.Describe
import KingIsDead.Effects
import KingIsDead.Explain
import KingIsDead.Hidden
import KingIsDead.Moves

import KingIsDead.Board
import KingIsDead.Score
import KingIsDead.Setup
import KingIsDead.Struggle
import KingIsDead.Types
