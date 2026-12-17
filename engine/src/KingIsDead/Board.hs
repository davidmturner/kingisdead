-- | The board: region borders and home regions.
module KingIsDead.Board
  ( borders
  , borderPairs
  , bordering
  , homeRegion
  ) where

import Data.List (sort)
import KingIsDead.Types

-- | The 13 borders between regions. The rulebook does not list these in words.
-- They were read from the board map: see @docs/rules.md@, Appendix A.
borderPairs :: [(Region, Region)]
borderPairs =
  [ (Moray, Strathclyde)
  , (Strathclyde, Lancaster)
  , (Strathclyde, Northumbria)
  , (Lancaster, Northumbria)
  , (Lancaster, Gwynedd)
  , (Lancaster, Warwick)
  , (Northumbria, Warwick)
  , (Northumbria, Essex)
  , (Gwynedd, Warwick)
  , (Gwynedd, Devon)
  , (Warwick, Essex)
  , (Warwick, Devon)
  , (Essex, Devon)
  ]

-- | Whether two regions border each other.
borders :: Region -> Region -> Bool
borders a b = (a, b) `elem` borderPairs || (b, a) `elem` borderPairs

-- | The regions bordering a region, in region order.
bordering :: Region -> [Region]
bordering r =
  sort ([b | (a, b) <- borderPairs, a == r] <> [a | (a, b) <- borderPairs, b == r])

-- | Each faction's home region (§3 step 3; §6.1–§6.3).
homeRegion :: Faction -> Region
homeRegion Scots = Moray
homeRegion Welsh = Gwynedd
homeRegion English = Essex
