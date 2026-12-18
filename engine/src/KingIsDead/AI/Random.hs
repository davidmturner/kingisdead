-- | The random computer player. Mainly for testing the engine.
module KingIsDead.AI.Random
  ( randomMove
  ) where

import Data.List (nub)
import KingIsDead.Effects (applyEffect)
import KingIsDead.Moves
import KingIsDead.Types
import System.Random (RandomGen, uniformR)

-- | Choose a random legal move in three steps: pass or a card, then how to
-- resolve the card, then the summon. Choosing step by step stops Assemble,
-- with its hundreds of placements, from swamping every other choice.
--
-- Returns 'Nothing' once the game has ended.
randomMove :: RandomGen g => GameState -> g -> Maybe (Move, g)
randomMove g gen0
  | Just _ <- ended g = Nothing
  | otherwise =
      let plays = legalPlays g
          options = Nothing : map Just (nub (map fst plays))
          (choice, gen1) = pick options gen0
       in Just $ case choice of
            Nothing -> (Pass, gen1)
            Just card ->
              let (effect, gen2) = pick [e | (c, e) <- plays, c == card] gen1
                  (summon, gen3) = pick (summonOptions (applyEffect (toAct g) effect g)) gen2
               in (Play card effect summon, gen3)

-- | A uniformly random element of a non-empty list.
pick :: RandomGen g => [a] -> g -> (a, g)
pick xs gen =
  let (i, gen') = uniformR (0, length xs - 1) gen
   in (xs !! i, gen')
