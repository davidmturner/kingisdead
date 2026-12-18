-- | Deciding the winner (§5.2, §5.3, §8.2, §8.3).
module KingIsDead.Score
  ( factionRanking
  , GameResult (..)
  , score
  , teams
  , lastPlayed
  ) where

import Data.Function (on)
import Data.List (groupBy, sortBy)
import Data.Maybe (fromMaybe)
import Data.Map.Strict qualified as Map
import Data.Ord (Down (..), comparing)
import KingIsDead.Types

-- | Factions from most to least powerful (§5.3 step 2), grouped into tiers.
--
-- More controlled regions is more powerful. Between factions with the same
-- number, the one that won a power struggle most recently is more powerful.
-- Struggles are resolved in space order, so the latest win is the
-- highest-numbered face-down space the faction controls.
--
-- Factions can share a tier only when neither has won a struggle.
factionRanking :: GameState -> [[Faction]]
factionRanking g =
  map (map fst) . groupBy ((==) `on` snd) . sortBy (comparing (Down . snd)) $
    [(f, (controlled f, latestWin f)) | f <- allFactions]
  where
    resolved =
      [ (s, holder (regions g Map.! rcRegion c))
      | (s, c) <- Map.toList (track g)
      , not (rcFaceUp c)
      ]
    controlled f = length [() | (_, Controlled f') <- resolved, f' == f]
    latestWin f = maximumMaybe [s | (s, Controlled f') <- resolved, f' == f]

maximumMaybe :: Ord a => [a] -> Maybe a
maximumMaybe [] = Nothing
maximumMaybe xs = Just (maximum xs)

data GameResult = GameResult
  { resultEnding :: Ending
  , resultRanking :: [[Faction]]
  -- ^ Faction power, for a coronation. Empty for an invasion.
  , resultWinners :: [Seat]
  -- ^ Normally one seat, or one team of two. More only if every tiebreak
  -- fails (house ruling C9).
  }
  deriving (Eq, Show)

-- | The two teams in a four-player game: players opposite each other (§8.1).
teams :: [[Seat]]
teams = [[Seat 0, Seat 2], [Seat 1, Seat 3]]

-- | The result of a game that has ended, or 'Nothing' if it has not.
score :: GameState -> Maybe GameResult
score g = do
  e <- ended g
  pure $ case (e, numPlayers g) of
    (Invasion, 4) -> GameResult Invasion [] (teamInvasion g)
    (Invasion, _) -> GameResult Invasion [] (soloInvasion g)
    (Coronation, 4) -> GameResult Coronation ranking (teamCoronation g ranking)
    (Coronation, _) -> GameResult Coronation ranking (soloCoronation g ranking)
  where
    ranking = factionRanking g

-- | Keep the candidates with the highest key.
best :: Ord k => (a -> k) -> [a] -> [a]
best _ [] = []
best key xs = let top = maximum (map key xs) in filter ((== top) . key) xs

court :: GameState -> Seat -> Pool
court g s = Map.findWithDefault emptyPool s (courts g)

-- | When a seat last played an action card. A seat that never played counts
-- as playing at time 0, before any action (house ruling C9).
lastPlayed :: GameState -> Seat -> Int
lastPlayed g s = fromMaybe 0 (Map.lookup s (lastPlayedAt g))

-- §5.2: most complete sets; tie goes to whoever most recently played a card.
soloInvasion :: GameState -> [Seat]
soloInvasion g =
  best (lastPlayed g) . best (completeSets . court g) $ seats (numPlayers g)

-- §5.3: most followers of the most powerful faction; then of the second most
-- powerful; then, as the designer clarified (rules D1), whoever stopped
-- playing action cards earliest. Cards left in hand do not matter.
soloCoronation :: GameState -> [[Faction]] -> [Seat]
soloCoronation g ranking =
  best (Down . lastPlayed g) . byFactions g ranking $ seats (numPlayers g)

-- | The first two coronation tiebreak steps, shared by solo and team play.
--
-- The rulebook does not say what to do when the second rank is shared (only
-- possible when two factions control no regions). House ruling C8: skip that
-- step.
byFactions :: GameState -> [[Faction]] -> [Seat] -> [Seat]
byFactions g ranking = stepTwo . stepOne
  where
    tier i = if i < length ranking then ranking !! i else []
    stepOne = case tier 0 of
      [f] -> best (count f . court g)
      _ -> id -- unreachable in a coronation: the leader controls 2+ regions
    stepTwo = case (tier 0, tier 1) of
      ([_], [f]) -> best (count f . court g)
      _ -> id

-- §8.2: teammates combine their courts; most complete sets; tie goes to the
-- team that most recently played a card.
teamInvasion :: GameState -> [Seat]
teamInvasion g =
  concat . best (maximum . map (lastPlayed g)) . best teamSets $ teams
  where
    teamSets t = completeSets (foldr (poolUnion . court g) emptyPool t)

-- §8.3: courts stay separate. The winning player's teammate also wins. The
-- last tiebreak goes to the team whose most recent action card was played
-- earliest (rules D1, applied to teams by house ruling C10).
teamCoronation :: GameState -> [[Faction]] -> [Seat]
teamCoronation g ranking =
  concat . best stoppedEarliest $ teamsOf (byFactions g ranking (seats 4))
  where
    teamsOf ss = [t | t <- teams, any (`elem` t) ss]
    stoppedEarliest t = Down (maximum (map (lastPlayed g) t))
