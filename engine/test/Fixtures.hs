-- | Helpers for building game states in tests.
module Fixtures
  ( setUp
  , withTrack
  , withRegion
  , withCourts
  , resolvedAs
  , withHolder
  , withSupply
  , withHands
  , apply
  , randomGame
  , firstSummon
  ) where

import Data.Map.Strict qualified as Map
import KingIsDead
import System.Random (StdGen, mkStdGen, uniformR)

setUp :: Int -> Mode -> Int -> GameState
setUp n m seed =
  either (error . show) id $
    newGame (SetupOptions n m (Seat 0)) (mkStdGen seed)

-- | Put the region cards in this order in spaces 1 to 8, all face up.
withTrack :: [Region] -> GameState -> GameState
withTrack rs g = g {track = Map.fromList (zip [1 ..] [RegionCard r True False | r <- rs])}

-- | Replace a region's followers.
withRegion :: Region -> [(Faction, Int)] -> GameState -> GameState
withRegion r fs g =
  g {regions = Map.adjust (\rs -> rs {followers = poolFromList fs}) r (regions g)}

withCourts :: [[(Faction, Int)]] -> GameState -> GameState
withCourts cs g = g {courts = Map.fromList (zip (seats (numPlayers g)) (map poolFromList cs))}

-- | A finished board: the regions in spaces 1, 2, ... were resolved in that
-- order with these outcomes. Any remaining spaces stay face up.
resolvedAs :: [(Region, Holder)] -> GameState -> GameState
resolvedAs outcomes g =
  checkEnd
    g
      { track =
          Map.fromList
            ( zip
                [1 ..]
                ( [RegionCard r False False | (r, _) <- outcomes]
                    <> [RegionCard r True False | r <- allRegions, r `notElem` map fst outcomes]
                )
            )
      , regions =
          Map.fromList
            [ (r, RegionState emptyPool h)
            | r <- allRegions
            , let h = maybe Open id (lookup r outcomes)
            ]
      }

-- | Set what sits in a region, leaving its followers alone.
withHolder :: Region -> Holder -> GameState -> GameState
withHolder r h g = g {regions = Map.adjust (\rs -> rs {holder = h}) r (regions g)}

withSupply :: [(Faction, Int)] -> GameState -> GameState
withSupply fs g = g {supply = poolFromList fs}

withHands :: [[Card]] -> GameState -> GameState
withHands hs g = g {hands = Map.fromList (zip (seats (numPlayers g)) hs)}

-- | Apply a move that the test expects to be legal.
apply :: Move -> GameState -> GameState
apply m g = either (error . show) id (applyMove m g)

-- | Play random legal moves until the game ends. Returns every state, first to
-- last.
randomGame :: StdGen -> GameState -> [GameState]
randomGame gen g = case legalMoves g of
  [] -> [g]
  ms ->
    let (i, gen') = uniformR (0, length ms - 1) gen
     in g : randomGame gen' (apply (ms !! i) g)

-- | The first legal summon in a state.
firstSummon :: GameState -> Summon
firstSummon g = case summonOptions g of
  (s : _) -> s
  [] -> Nothing
