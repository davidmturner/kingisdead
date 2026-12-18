-- | Plain-English descriptions of game states and moves, for the terminal
-- client and game logs.
module KingIsDead.Describe
  ( describeMove
  , describeEffect
  , describeSummon
  , describeBoard
  , describePool
  , struggles
  , describeConsequences
  , factionName
  , aFollower
  , cardName
  ) where

import Data.List (intercalate)
import Data.Map.Strict qualified as Map
import KingIsDead.Struggle (contestedSlot)
import KingIsDead.Types

factionName :: Faction -> String
factionName Scots = "Scottish"
factionName Welsh = "Welsh"
factionName English = "English"

-- | "a Scottish follower", "a Welsh follower" or "an English follower".
aFollower :: Faction -> String
aFollower English = "an English follower"
aFollower f = "a " <> factionName f <> " follower"

cardName :: Card -> String
cardName c = case c of
  ScottishSupport -> "Scottish Support"
  WelshSupport -> "Welsh Support"
  EnglishSupport -> "English Support"
  other -> show other

-- | For example "3 Scottish, 1 English", or "none".
describePool :: Pool -> String
describePool p = case [show n <> " " <> factionName f | (f, n) <- poolToList p, n > 0] of
  [] -> "none"
  xs -> intercalate ", " xs

-- | For example "plays Assemble: a Scottish follower to Moray, …; summons a
-- Welsh follower from Devon".
describeMove :: Move -> String
describeMove Pass = "passes"
describeMove (Play c e s) = "plays " <> cardName c <> ": " <> describeEffect e <> "; " <> describeSummon s

describeEffect :: Effect -> String
describeEffect e = case e of
  NoEffect -> "no effect"
  PlaceFollowers ps -> intercalate ", " [someFollowers fs <> " to " <> show r | (r, fs) <- runs ps]
  SwapRegionCards a b d ->
    "swaps the region cards in spaces "
      <> show a
      <> " and "
      <> show b
      <> maybe ", with no disc left to place" (\r -> ", negotiation disc on " <> show r) d
  SwapFollowers (a, fa) (b, fb) ->
    "swaps " <> someFollowers fa <> " in " <> show a <> " with " <> someFollowers fb <> " in " <> show b
  MoveFollowers a b fs -> "moves " <> someFollowers fs <> " from " <> show a <> " to " <> show b
  Adjust cs -> intercalate ", " (map change (runs (map split cs)))
  Copy c e' -> "copies " <> cardName c <> ", which " <> describeEffect e'
  where
    split (Put r f) = ((True, r), f)
    split (Take r f) = ((False, r), f)
    change ((True, r), fs) = "places " <> someFollowers fs <> " in " <> show r
    change ((False, r), fs) = "returns " <> someFollowers fs <> " from " <> show r <> " to the supply"

-- | Consecutive entries with the same key, grouped.
runs :: Eq k => [(k, v)] -> [(k, [v])]
runs [] = []
runs ((k, v) : rest) =
  let (same, other) = span ((== k) . fst) rest
   in (k, v : map snd same) : runs other

-- | For example "two Scottish followers", or "a Welsh follower and an
-- English follower".
someFollowers :: [Faction] -> String
someFollowers fs =
  intercalate
    " and "
    [ if n == 1 then aFollower f else numberWord n <> " " <> factionName f <> " followers"
    | f <- allFactions
    , let n = length (filter (== f) fs)
    , n > 0
    ]
  where
    numberWord n = case n of
      2 -> "two"
      3 -> "three"
      _ -> show n

describeSummon :: Summon -> String
describeSummon Nothing = "no follower left to summon"
describeSummon (Just (r, f)) = "summons " <> aFollower f <> " from " <> show r

-- | The power struggles between two states, in track order, with each
-- region's outcome. A struggle is the only thing that turns a region card
-- face down, so this does not mistake a Negotiate swap for a struggle.
struggles :: GameState -> GameState -> [(Region, Holder)]
struggles before after =
  [ (rcRegion c, maybe Open holder (Map.lookup (rcRegion c) (regions after)))
  | (s, c) <- Map.toAscList (track after)
  , not (rcFaceUp c)
  , Just c0 <- [Map.lookup s (track before)]
  , rcFaceUp c0
  ]

-- | What a move led to, beyond the move itself: power struggles and the end
-- of the game. For example "Power struggle in Moray: Scottish control."
describeConsequences :: GameState -> GameState -> [String]
describeConsequences before after =
  [ "Power struggle in " <> show r <> ": " <> outcome h <> "."
  | (r, h) <- struggles before after
  ]
    <> case (ended before, ended after) of
      (Nothing, Just Invasion) -> ["Three regions are unstable: France invades and the game ends."]
      (Nothing, Just Coronation) -> ["Every region has been fought over: a new monarch is crowned and the game ends."]
      _ -> []
  where
    outcome h = case h of
      Controlled f -> factionName f <> " control"
      Unstable -> "unstable"
      Open -> "still open"

-- | A text picture of the board, the supply and every court.
describeBoard :: GameState -> String
describeBoard g =
  unlines $
    [ "Space  Region       Holder        Followers"
    ]
      <> [ concat
             [ pad 7 (show s <> marker s)
             , pad 13 (show (rcRegion c))
             , pad 14 (holderName (holderOf (rcRegion c)) <> negotiated c)
             , describePool (followersOf (rcRegion c))
             ]
         | (s, c) <- Map.toAscList (track g)
         ]
      <> [ ""
         , "Supply: " <> describePool (supply g)
         , "Instability discs in France: " <> show (3 - length [() | rs <- Map.elems (regions g), holder rs == Unstable])
         ]
      <> [ "Seat " <> show (i + 1) <> ": court " <> describePool (Map.findWithDefault emptyPool s (courts g))
             <> "; " <> show (length (Map.findWithDefault [] s (hands g))) <> " cards in hand"
             <> maybe "" (\c -> "; last played " <> cardName c) (topDiscard s)
         | s@(Seat i) <- seats (numPlayers g)
         ]
  where
    marker s = if Just s == contestedSlot g then "*" else ""
    holderOf r = maybe Open holder (Map.lookup r (regions g))
    followersOf r = maybe emptyPool followers (Map.lookup r (regions g))
    negotiated c = if rcNegotiated c then " (disc)" else ""
    topDiscard s = case Map.findWithDefault [] s (discards g) of
      (c : _) -> Just c
      [] -> Nothing
    pad n str = take n (str <> replicate n ' ')
    holderName h = case h of
      Open -> "open"
      Controlled f -> factionName f
      Unstable -> "unstable"
