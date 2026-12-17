-- | Helpers for building game states in tests.
module Fixtures
  ( setUp
  , withTrack
  , withRegion
  , withCourts
  , resolvedAs
  ) where

import Data.Map.Strict qualified as Map
import KingIsDead
import System.Random (mkStdGen)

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
