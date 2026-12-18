-- | Building a move one choice at a time, for human players. The choices
-- come from 'legalMoves', so a player can only ever build a legal move.
module KingIsDead.Choices
  ( Step (..)
  , moveSteps
  , nextChoices
  , completeMove
  , describeStep
  ) where

import Data.List (isPrefixOf, nub, sortOn)
import KingIsDead.Describe
import KingIsDead.Moves (legalMoves)
import KingIsDead.Types

-- | One choice within a move.
data Step
  = ChoosePass
  | ChooseCard Card
  | ChooseNoEffect
  | ChoosePlace Faction Region
  | ChooseSpaces Slot Slot
  | ChooseDisc (Maybe Region)
  | ChooseFrom Region [Faction]
  | ChooseWith Region [Faction]
  | ChooseInto Region
  | ChooseReturn Faction Region
  | ChooseCopy Card
  | ChooseSummon Summon
  deriving (Eq, Ord, Show)

-- | The choices that make up a move, in the order a player makes them.
moveSteps :: Move -> [Step]
moveSteps Pass = [ChoosePass]
moveSteps (Play c e s) = ChooseCard c : effectSteps e <> [ChooseSummon s]
  where
    effectSteps eff = case eff of
      NoEffect -> [ChooseNoEffect]
      PlaceFollowers ps -> [ChoosePlace f r | (r, f) <- sortOn snd ps]
      SwapRegionCards a b d -> [ChooseSpaces a b, ChooseDisc d]
      SwapFollowers (a, fa) (b, fb) -> [ChooseFrom a fa, ChooseWith b fb]
      MoveFollowers a b fs -> [ChooseFrom a fs, ChooseInto b]
      Adjust cs -> map change cs
      Copy copied e' -> ChooseCopy copied : effectSteps e'
    change (Put r f) = ChoosePlace f r
    change (Take r f) = ChooseReturn f r

-- | The options for the next choice, given the choices made so far. Empty
-- when the choices already make a complete move.
nextChoices :: GameState -> [Step] -> [Step]
nextChoices g path =
  nub
    [ next
    | m <- legalMoves g
    , let steps = moveSteps m
    , path `isPrefixOf` steps
    , next : _ <- [drop (length path) steps]
    ]

-- | The move these choices make, if they make a complete legal move.
completeMove :: GameState -> [Step] -> Maybe Move
completeMove g path = case [m | m <- legalMoves g, moveSteps m == path] of
  [m] -> Just m
  _ -> Nothing

describeStep :: Step -> String
describeStep s = case s of
  ChoosePass -> "Pass"
  ChooseCard c -> "Play " <> cardName c
  ChooseNoEffect -> "No effect is possible"
  ChoosePlace f r -> "Place " <> aFollower f <> " in " <> show r
  ChooseSpaces a b -> "Swap the region cards in spaces " <> show a <> " and " <> show b
  ChooseDisc Nothing -> "No negotiation disc left to place"
  ChooseDisc (Just r) -> "Put the negotiation disc on " <> show r
  ChooseFrom r fs -> "Move " <> followers' fs <> " out of " <> show r
  ChooseWith r fs -> "in exchange for " <> followers' fs <> " from " <> show r
  ChooseInto r -> "into " <> show r
  ChooseReturn f r -> "Return " <> aFollower f <> " from " <> show r <> " to the supply"
  ChooseCopy c -> "Copy " <> cardName c
  ChooseSummon Nothing -> "No follower is left to summon"
  ChooseSummon (Just (r, f)) -> "Summon " <> aFollower f <> " from " <> show r
  where
    followers' fs = unwords' (map aFollower fs)
    unwords' [] = "nothing"
    unwords' [x] = x
    unwords' xs = foldr1 (\a b -> a <> " and " <> b) xs
