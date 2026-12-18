-- | The greedy computer player: tries every legal move one step ahead and
-- keeps the one the evaluator likes best.
module KingIsDead.AI.Greedy
  ( greedyMove
  ) where

import Data.List (maximumBy)
import Data.Ord (comparing)
import KingIsDead.AI.Evaluate (evaluate)
import KingIsDead.Apply (applyLegal)
import KingIsDead.Effects (applyEffect)
import KingIsDead.Moves
import KingIsDead.Types

-- | The best move one step ahead. Each card and effect is scored with its
-- best summon. Returns 'Nothing' once the game has ended.
greedyMove :: GameState -> Maybe Move
greedyMove g
  | Just _ <- ended g = Nothing
  | otherwise = Just (fst (maximumBy (comparing snd) (passOption : playOptions)))
  where
    seat = toAct g
    value m = evaluate seat (applyLegal m g)
    passOption = (Pass, value Pass)
    playOptions =
      [ bestSummon card effect
      | (card, effect) <- legalPlays g
      ]
    bestSummon card effect =
      maximumBy
        (comparing snd)
        [ (m, value m)
        | s <- summonOptions (applyEffect seat effect g)
        , let m = Play card effect s
        ]
