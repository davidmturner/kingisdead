-- | Taking a turn: playing a card or passing (§4.1, §4.3, §4.4).
module KingIsDead.Apply
  ( MoveError (..)
  , applyMove
  , applyLegal
  , nextSeat
  ) where

import Data.List (delete)
import Data.Map.Strict qualified as Map
import KingIsDead.Effects
import KingIsDead.Moves
import KingIsDead.Struggle
import KingIsDead.Types

data MoveError
  = GameOver
  | IllegalPlay Card Effect
  | IllegalSummon Summon
  deriving (Eq, Show)

-- | The next seat clockwise.
nextSeat :: GameState -> Seat -> Seat
nextSeat g (Seat s) = Seat ((s + 1) `mod` numPlayers g)

-- | Apply a move by the seat to act, if it is legal.
applyMove :: Move -> GameState -> Either MoveError GameState
applyMove move g
  | Just _ <- ended g = Left GameOver
  | otherwise = case move of
      Pass -> Right (applyLegal Pass g)
      Play card effect summon
        | (card, effect) `notElem` legalPlays g -> Left (IllegalPlay card effect)
        | summon `notElem` summonOptions (applyEffect (toAct g) effect g) -> Left (IllegalSummon summon)
        | otherwise -> Right (applyLegal move g)

-- | Apply a move without checking it. Only for moves taken from
-- 'legalMoves' or built from 'legalPlays' and 'summonOptions', such as by
-- the computer players, which try many moves.
applyLegal :: Move -> GameState -> GameState
applyLegal Pass g = pass g
applyLegal (Play card effect summon) g =
  let seat = toAct g
   in finishAction seat card effect (summonFollower seat summon (applyEffect seat effect g))

-- | Passing forfeits the turn. When every player has passed in sequence, the
-- contested region's power struggle is resolved, and play continues with the
-- next player (§4.1, §4.2).
pass :: GameState -> GameState
pass g =
  let g' = g {toAct = nextSeat g (toAct g), passStreak = passStreak g + 1}
   in if passStreak g' >= numPlayers g'
        then maybe g' snd (resolveStruggle g')
        else g'

-- | Discard the card and record the action (§4.3).
finishAction :: Seat -> Card -> Effect -> GameState -> GameState
finishAction seat card effect g =
  g
    { hands = Map.adjust (delete card) seat (hands g)
    , discards = Map.insertWith (<>) seat [card] (discards g)
    , actionsTaken = n
    , lastPlayedAt = Map.insert seat n (lastPlayedAt g)
    , lastAction = Just (LastAction seat card effect)
    , passStreak = 0
    , toAct = nextSeat g seat
    }
  where
    n = actionsTaken g + 1
