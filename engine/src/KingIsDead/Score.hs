-- | Deciding the winner (§5.2, §5.3, §8.2, §8.3).
module KingIsDead.Score
  ( factionRanking
  , GameResult (..)
  , score
  , teams
  , lastPlayed
  , plotHolder
  ) where

import Data.Function (on)
import Data.List (groupBy, minimumBy, sortBy)
import Data.Maybe (fromMaybe, listToMaybe)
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
  , resultPlot :: Maybe (Seat, Faction)
  -- ^ In a coronation, who revealed Plot and the faction it counted as.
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
    (Invasion, 4) -> GameResult Invasion [] (teamInvasion g) Nothing
    (Invasion, _) -> GameResult Invasion [] (soloInvasion g) Nothing
    (Coronation, _) -> case plotHolder g of
      Nothing -> GameResult Coronation ranking (crown g Nothing) Nothing
      Just s ->
        -- The first faction that lets the holder win, alone if possible.
        let options = [(f, crown (withPlot s f) (Just s)) | f <- allFactions]
            suits (_, ws) = (Down (s `elem` ws), length ws)
            (chosen, winners) = minimumBy (comparing suits) options
         in GameResult Coronation ranking winners (Just (s, chosen))
  where
    ranking = factionRanking g
    crown st plot
      | numPlayers g == 4 = teamCoronation st ranking plot
      | otherwise = soloCoronation st ranking plot
    withPlot s f = g {courts = Map.insertWith poolUnion s (poolSingleton f) (courts g)}

-- | The seat holding Plot, if any (§7.4). Plot can never be played, so its
-- holder keeps it to the end.
plotHolder :: GameState -> Maybe Seat
plotHolder g = listToMaybe [s | (s, h) <- Map.toList (hands g), Plot `elem` h]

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
--
-- In the advanced game, Plot counts as one follower of a faction its holder
-- chooses: 'score' tries each and keeps the one that suits the holder best.
-- If its holder is still tied after both faction steps, they win, in place of
-- the last tiebreak (§7.4, D12). Plot counts only in a coronation (D2).
soloCoronation :: GameState -> [[Faction]] -> Maybe Seat -> [Seat]
soloCoronation g ranking plot = case plot of
  Just s | s `elem` tied -> [s]
  _ -> best (Down . lastPlayed g) tied
  where
    tied = byFactions g ranking (seats (numPlayers g))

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
-- Plot works as in 'soloCoronation', and its holder's teammate wins too.
teamCoronation :: GameState -> [[Faction]] -> Maybe Seat -> [Seat]
teamCoronation g ranking plot = case plot of
  Just s | s `elem` tied -> concat (teamsOf [s])
  _ -> concat . best stoppedEarliest $ teamsOf tied
  where
    tied = byFactions g ranking (seats 4)
    teamsOf ss = [t | t <- teams, any (`elem` t) ss]
    stoppedEarliest t = Down (maximum (map (lastPlayed g) t))
