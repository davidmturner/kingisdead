-- | How the winner was decided, step by step, in plain English. Follows the
-- same steps as "KingIsDead.Score".
module KingIsDead.Explain
  ( explainResult
  ) where

import Data.List (intercalate)
import Data.Map.Strict qualified as Map
import Data.Ord (Down (..))
import KingIsDead.Describe (aFollower, factionName)
import KingIsDead.Score (GameResult (..), lastPlayed, score, teams)
import KingIsDead.Types

-- | Sentences explaining the result. Empty while the game goes on.
explainResult :: GameState -> [String]
explainResult g = case ended g of
  Nothing -> []
  Just Invasion
    | numPlayers g == 4 -> invasion g (map Team teams)
    | otherwise -> invasion g (map Solo (seats (numPlayers g)))
  Just Coronation -> coronation g

-- | Who competes: one seat, or a team of two in a four-player game.
data Side = Solo Seat | Team [Seat]
  deriving (Eq)

sideName :: Side -> String
sideName (Solo s) = seatName s
sideName (Team ss) = "Seats " <> joinAnd [show (i + 1) | Seat i <- ss]

sideSeats :: Side -> [Seat]
sideSeats (Solo s) = [s]
sideSeats (Team ss) = ss

seatName :: Seat -> String
seatName (Seat i) = "Seat " <> show (i + 1)

joinAnd :: [String] -> String
joinAnd [] = ""
joinAnd [x] = x
joinAnd xs = intercalate ", " (init xs) <> " and " <> last xs

-- | "Seat 1 and Seat 2" or "Seats 1 and 3 and Seats 2 and 4": names for a
-- group of sides.
names :: [Side] -> String
names ss@(Solo _ : _) | all isSolo ss = "Seats " <> joinAnd [show (i + 1) | Solo (Seat i) <- ss]
  where
    isSolo (Solo _) = True
    isSolo _ = False
names ss = joinAnd (map sideName ss)

best :: Ord k => (a -> k) -> [a] -> [a]
best _ [] = []
best key xs = let top = maximum (map key xs) in filter ((== top) . key) xs

court :: GameState -> Seat -> Pool
court g s = Map.findWithDefault emptyPool s (courts g)

sideCourt :: GameState -> Side -> Pool
sideCourt g side = foldr (poolUnion . court g) emptyPool (sideSeats side)

-- | "Seat 1 has 2, Seat 2 has 3 and Seat 3 has 1."
tally :: (a -> String) -> (a -> Int) -> [a] -> String
tally name n xs = joinAnd [name x <> " " <> verb x <> " " <> show (n x) | x <- xs] <> "."
  where
    verb x = if take 6 (name x) == "Seats " then "have" else "has"

won :: [Side] -> String
won [side] = sideName side <> (if length (sideSeats side) > 1 then " win." else " wins.")
won sides = names sides <> " share the win."

-- §5.2 and §8.2.
invasion :: GameState -> [Side] -> [String]
invasion g sides =
  [ "Three regions are unstable."
  , (if teamGame then "The team" else "The player")
      <> " with the most complete sets wins. A set is one Scottish, one Welsh and one English follower"
      <> (if teamGame then ", and teammates count their courts together." else ".")
  , "Complete sets: " <> tally sideName sets sides
  ]
    <> case best sets sides of
      [w] -> [sideName w <> " " <> have w <> " the most. " <> won [w]]
      tied ->
        let recent = best (\side -> maximum (map (lastPlayed g) (sideSeats side))) tied
         in [ names tied <> " tie, so the side that played a card most recently wins."
            , case recent of
                [w] -> won [w]
                _ -> "They played at the same time. " <> won recent
            ]
  where
    sets = completeSets . sideCourt g
    teamGame = numPlayers g == 4
    have side = if length (sideSeats side) > 1 then "have" else "has"

-- §5.3 and §8.3. Plot (§7.4) is counted by adding its follower to its
-- holder's court, as "KingIsDead.Score" does.
coronation :: GameState -> [String]
coronation g0 =
  [ "Every region has been fought over."
  , powerSentence
  ]
    <> rankingNotes
    <> plotNote
    <> step1
  where
    plot = score g0 >>= resultPlot
    g = case plot of
      Just (s, f) -> g0 {courts = Map.insertWith poolUnion s (poolSingleton f) (courts g0)}
      Nothing -> g0
    plotNote = case plot of
      Just (s, f) -> [seatName s <> " reveals Plot, which counts as " <> aFollower f <> " in their court."]
      Nothing -> []
    ranking = factionRanking' g
    tier i = if i < length ranking then ranking !! i else []
    controlled f = length [() | rs <- Map.elems (regions g), holder rs == Controlled f]
    peoples f = case f of
      Scots -> "the Scots"
      Welsh -> "the Welsh"
      English -> "the English"
    regionsText n = if n == 1 then "1 region" else show n <> " regions"
    powerSentence =
      "Power after the struggles, strongest first: "
        <> joinAnd [joinAnd (map peoples t) <> " with " <> regionsText (controlled (head' t)) | t <- ranking]
        <> "."
    rankingNotes =
      [ capitalise (peoples (head' a)) <> " rank above " <> peoples (head' b) <> ": both control " <> regionsText (controlled (head' a)) <> ", and " <> peoples (head' a) <> " won a power struggle more recently."
      | (a, b) <- zip ranking (drop 1 ranking)
      , controlled (head' a) == controlled (head' b)
      ]
    seatsInPlay = seats (numPlayers g)
    teamGame = numPlayers g == 4
    count' f s = count f (court g s)
    finish ws
      | teamGame = let ts = [t | t <- teams, any (`elem` t) ws] in [won (map Team ts)]
      | otherwise = [won (map Solo ws)]
    step1 = case tier 0 of
      [f] ->
        let top = best (count' f) seatsInPlay
         in ( "The player with the most " <> factionName f <> " followers wins"
                <> (if teamGame then ", and their teammate wins with them." else ".")
            )
              : ("Each court's " <> factionName f <> " followers: " <> tally seatName (count' f) seatsInPlay)
              : decide1 top
      _ -> step3 seatsInPlay
    decide1 [w] = (seatName w <> " has the most.") : finish [w]
    decide1 tied = case (tier 0, tier 1) of
      ([_], [f2]) ->
        let top = best (count' f2) tied
         in ( names (map Solo tied) <> " tie, so the second strongest faction decides: "
                <> factionName f2 <> " followers. " <> tally seatName (count' f2) tied
            )
              : case top of
                [w] -> (seatName w <> " has the most.") : finish [w]
                _ -> step3 top
      _ ->
        ( names (map Solo tied)
            <> " tie. The second rank is shared, so that tiebreak is skipped (house ruling C8)."
        )
          : step3 tied
    step3 tied
      | Just (s, _) <- plot
      , s `elem` tied =
          [ "Still tied, and " <> seatName s <> " holds Plot, which wins the tie (§7.4)."
          , if teamGame then won [Team (concat [t | t <- teams, s `elem` t])] else won [Solo s]
          ]
      | teamGame =
          let ts = [t | t <- teams, any (`elem` t) tied]
              latest t = maximum (map (lastPlayed g) t)
              winners = best (Down . latest) ts
           in ("Still tied, so the team whose most recent card was played earliest wins (house ruling C10).")
                : [won (map Team winners)]
      | otherwise =
          let winners = best (Down . lastPlayed g) tied
           in ("Still tied, so the player who stopped playing cards earliest wins (designer ruling D1).")
                : case winners of
                  [w] -> [won [Solo w]]
                  _ -> ["They stopped at the same time. " <> won (map Solo winners)]
    head' (x : _) = x
    head' [] = Scots
    capitalise (c : cs) = toEnum (fromEnum c - 32) : cs
    capitalise [] = []

factionRanking' :: GameState -> [[Faction]]
factionRanking' g = maybe [] resultRanking (score g)
