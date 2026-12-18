-- | A quick estimate of how good a position is for one seat. Used by the
-- greedy player, and later as the playout policy for tree search.
--
-- This is a heuristic, not a rule. The tree-search player also uses it to
-- rank moves and to score positions at the end of its playouts.
module KingIsDead.AI.Evaluate
  ( evaluate
  , invasionRisk
  , projectedRanking
  ) where

import Data.List (sortOn)
import Data.Map.Strict qualified as Map
import Data.Ord (Down (..))
import KingIsDead.Score
import KingIsDead.Struggle (instabilityOnBoard)
import KingIsDead.Types

-- | Higher is better for the seat. A finished game scores +1000 for a win
-- (shared wins are split) and -1000 for a loss.
evaluate :: Seat -> GameState -> Double
evaluate seat g = case score g of
  Just result
    | seat `elem` resultWinners result -> 1000 / fromIntegral (length (resultWinners result))
    | otherwise -> -1000
  Nothing ->
    (1 - risk) * coronationValue + risk * 2 * invasionValue + reserve
  where
    risk = invasionRisk g
    (allies, opponents) = sides g seat
    courtOf s = Map.findWithDefault emptyPool s (courts g)

    -- How far ahead the seat's side is in each faction, weighted by how
    -- likely that faction is to be crowned. Plot counts as a follower of the
    -- faction likeliest to be crowned (§7.4).
    ranked = projectedRanking g
    coronationValue =
      sum [w * fromIntegral (lead f) | (f, w) <- zip ranked [1.0, 0.3, 0.05]]
    lead f = maxOr0 [count f (courtOf s) + plotFor s f | s <- allies] - maxOr0 [count f (courtOf s) | s <- opponents]
    hand = Map.findWithDefault [] seat (hands g)
    plotFor s f = if s == seat && Plot `elem` hand && take 1 ranked == [f] then 1 else 0

    -- Complete sets compared with the best opponent. In a four-player game,
    -- teammates' courts are combined (§8.2).
    invasionValue = fromIntegral (setsOf allies - opponentSets)
    setsOf ss = completeSets (foldr (poolUnion . courtOf) emptyPool ss)
    opponentSets
      | numPlayers g == 4 = setsOf opponents
      | otherwise = maxOr0 [setsOf [s] | s <- opponents]

    -- Holding cards back keeps options open, but a card is worth less as
    -- fewer regions are left to fight over. Plot can never be played.
    reserve = reserveWeight * fromIntegral (length (filter (/= Plot) hand)) * regionsLeft / 8
    regionsLeft = fromIntegral (length [() | rs <- Map.elems (regions g), holder rs == Open])

reserveWeight :: Double
reserveWeight = 1.5

maxOr0 :: [Int] -> Int
maxOr0 [] = 0
maxOr0 xs = maximum xs

-- | The seat and its teammate, and everyone else.
sides :: GameState -> Seat -> ([Seat], [Seat])
sides g seat = case teammate (numPlayers g) seat of
  Just mate -> ([seat, mate], [s | s <- seats 4, s /= seat, s /= mate])
  Nothing -> ([seat], [s | s <- seats (numPlayers g), s /= seat])

-- | Factions from most to least likely to be crowned: regions already
-- controlled, plus open regions where the faction currently has the most
-- followers.
projectedRanking :: GameState -> [Faction]
projectedRanking g = sortOn (Down . projected) allFactions
  where
    projected f = length [() | rs <- Map.elems (regions g), wouldHold rs == Just f]
    wouldHold rs = case holder rs of
      Controlled f -> Just f
      Unstable -> Nothing
      Open -> leader (followers rs)
    leader pool = case [f | (f, n) <- poolToList pool, n == top pool, n > 0] of
      [f] -> Just f
      _ -> Nothing
    top pool = maximum (map snd (poolToList pool))

-- | A rough chance, from 0 to 1, that the game ends in an invasion: the
-- instability discs already placed, plus half a disc for each open region
-- that is currently tied or empty.
invasionRisk :: GameState -> Double
invasionRisk g = min 1 ((placed + 0.5 * tiedOrEmpty) / 3) ** 2
  where
    placed = fromIntegral (instabilityOnBoard g)
    tiedOrEmpty = fromIntegral (length [() | rs <- Map.elems (regions g), holder rs == Open, tied (followers rs)])
    tied pool =
      let top = maximum (map snd (poolToList pool))
       in top == 0 || length [() | (_, n) <- poolToList pool, n == top] > 1
