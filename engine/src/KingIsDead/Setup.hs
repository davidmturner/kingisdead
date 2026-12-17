-- | Game setup (§3, §3.1).
module KingIsDead.Setup
  ( SetupOptions (..)
  , SetupError (..)
  , followersPerFaction
  , newGame
  , shuffle
  ) where

import Data.Map.Strict qualified as Map
import KingIsDead.Board (homeRegion)
import KingIsDead.Types
import System.Random (RandomGen, uniformR)

data SetupOptions = SetupOptions
  { optPlayers :: Int
  , optMode :: Mode
  , optStartSeat :: Seat
  -- ^ The start player (§3 step 7). The rulebook picks the player who most
  -- recently visited a castle, so the caller decides.
  }
  deriving (Eq, Show)

data SetupError
  = UnsupportedPlayerCount Int
  | StartSeatOutOfRange Seat
  deriving (Eq, Show)

-- | Followers of each faction in play. A two-player game first returns two of
-- each faction to the box (§3 step 2).
followersPerFaction :: Int -> Int
followersPerFaction 2 = 16
followersPerFaction _ = 18

-- | Set up a new game. All randomness comes from the generator, so the same
-- options and generator always give the same game.
newGame :: RandomGen g => SetupOptions -> g -> Either SetupError GameState
newGame opts g0
  | n < 2 || n > 4 = Left (UnsupportedPlayerCount n)
  | start `notElem` seats n = Left (StartSeatOutOfRange start)
  | otherwise =
      Right
        GameState
          { numPlayers = n
          , mode = optMode opts
          , regions = Map.fromList regionList
          , supply = poolFromList [(f, 1) | f <- afterRegions]
          , courts = Map.fromList courtList
          , hands = Map.fromList (zip (seats n) handList)
          , discards = Map.fromList [(s, []) | s <- seats n]
          , track = Map.fromList (zip [1 ..] [RegionCard r True False | r <- trackOrder])
          , negotiationDiscs = Map.fromList [(s, 1) | s <- seats n]
          , toAct = start
          , passStreak = 0
          , actionsTaken = 0
          , lastPlayedAt = Map.empty
          , handEmptiedAt = Map.empty
          , ended = Nothing
          }
  where
    n = optPlayers opts
    start = optStartSeat opts

    -- §3 step 3: two followers of each faction in its home region.
    home f = (homeRegion f, poolFromList [(f, 2)])
    homes = Map.fromList (map home allFactions)

    -- §3 step 4.1: every other follower goes into the bag.
    bag = concat [replicate (followersPerFaction n - 2) f | f <- allFactions]
    (shuffledBag, g1) = shuffle bag g0

    -- §3 step 4.2: two random followers to each player's court.
    (courtList, afterCourts) = dealCourts (seats n) shuffledBag
    dealCourts [] rest = ([], rest)
    dealCourts (s : ss) rest =
      let (mine, rest') = splitAt 2 rest
          (others, rest'') = dealCourts ss rest'
       in ((s, poolFromList [(f, 1) | f <- mine]) : others, rest'')

    -- §3 step 4.3: fill each region to four followers.
    (regionList, afterRegions) = fillRegions allRegions afterCourts
    fillRegions [] rest = ([], rest)
    fillRegions (r : rs) rest =
      let start' = Map.findWithDefault emptyPool r homes
          (drawn, rest') = splitAt (4 - total start') rest
          pool = foldr (`add` 1) start' drawn
          (others, rest'') = fillRegions rs rest'
       in ((r, RegionState pool Open) : others, rest'')

    -- §3 step 6.3: region cards shuffled and dealt face up to spaces 1 to 8.
    (trackOrder, g2) = shuffle allRegions g1

    -- §3 step 6.1, and §3.1 for the advanced game.
    (cunningDeck, _) = shuffle cunningCards g2
    handList = case optMode opts of
      Basic -> replicate n basicHand
      Advanced ->
        [ filter (`notElem` supportCards) basicHand
            <> take 3 (drop (3 * i) cunningDeck)
        | i <- [0 .. n - 1]
        ]

-- | Uniform random shuffle (Fisher–Yates, by repeated random selection).
shuffle :: RandomGen g => [a] -> g -> ([a], g)
shuffle [] g = ([], g)
shuffle xs g =
  let (i, g') = uniformR (0, length xs - 1) g
   in case splitAt i xs of
        (before, chosen : after) ->
          let (rest, g'') = shuffle (before <> after) g'
           in (chosen : rest, g'')
        (_, []) -> (xs, g') -- unreachable: 0 <= i < length xs
