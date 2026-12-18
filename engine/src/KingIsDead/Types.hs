-- | Core types for the game state. Rules references (§) are to @docs/rules.md@.
module KingIsDead.Types
  ( -- * Factions and followers
    Faction (..)
  , allFactions
  , Pool
  , emptyPool
  , poolFromList
  , poolSingleton
  , count
  , total
  , add
  , remove
  , poolUnion
  , poolToList
  , completeSets

    -- * Regions
  , Region (..)
  , allRegions
  , Holder (..)
  , RegionState (..)

    -- * Cards
  , Card (..)
  , basicHand
  , supportCards
  , cunningCards

    -- * Region-card track
  , Slot
  , RegionCard (..)

    -- * Players
  , Seat (..)
  , seats
  , teammate

    -- * Game state
  , Mode (..)
  , Ending (..)
  , GameState (..)

    -- * Moves
  , Effect (..)
  , Change (..)
  , effective
  , Summon
  , Move (..)
  , LastAction (..)
  , followersOnBoard
  , followerTotal
  ) where

import Data.Map.Strict (Map)
import Data.Map.Strict qualified as Map

-- ---------------------------------------------------------------------------
-- Factions and followers

-- | The three factions (§1).
data Faction = Scots | Welsh | English
  deriving (Eq, Ord, Show, Read, Enum, Bounded)

allFactions :: [Faction]
allFactions = [minBound .. maxBound]

-- | A number of followers of each faction. Followers of one faction are
-- identical in the rules, so only counts are kept.
newtype Pool = Pool (Map Faction Int)
  deriving (Eq, Ord)

instance Show Pool where
  show p = "poolFromList " <> show (poolToList p)

emptyPool :: Pool
emptyPool = Pool Map.empty

-- | Build a pool from (faction, count) pairs. Repeated factions are summed.
poolFromList :: [(Faction, Int)] -> Pool
poolFromList = foldr (\(f, n) p -> add f n p) emptyPool

poolSingleton :: Faction -> Pool
poolSingleton f = add f 1 emptyPool

count :: Faction -> Pool -> Int
count f (Pool m) = Map.findWithDefault 0 f m

total :: Pool -> Int
total (Pool m) = sum m

-- | Add followers. A negative or zero amount leaves the pool unchanged.
add :: Faction -> Int -> Pool -> Pool
add f n (Pool m)
  | n <= 0 = Pool m
  | otherwise = Pool (Map.insertWith (+) f n m)

-- | Remove up to @n@ followers of a faction. Never goes below zero.
remove :: Faction -> Int -> Pool -> Pool
remove f n (Pool m)
  | n <= 0 = Pool m
  | otherwise = Pool (Map.update dec f m)
  where
    dec c = let c' = c - n in if c' > 0 then Just c' else Nothing

poolUnion :: Pool -> Pool -> Pool
poolUnion (Pool a) (Pool b) = Pool (Map.unionWith (+) a b)

-- | Counts for every faction, including zeros, in faction order.
poolToList :: Pool -> [(Faction, Int)]
poolToList p = [(f, count f p) | f <- allFactions]

-- | Complete sets: one follower from each faction (§5.2).
completeSets :: Pool -> Int
completeSets p = minimum [count f p | f <- allFactions]

-- ---------------------------------------------------------------------------
-- Regions

-- | The eight regions of Britain (§2.1).
data Region
  = Moray
  | Strathclyde
  | Lancaster
  | Northumbria
  | Gwynedd
  | Warwick
  | Essex
  | Devon
  deriving (Eq, Ord, Show, Read, Enum, Bounded)

allRegions :: [Region]
allRegions = [minBound .. maxBound]

-- | What sits in a region after its power struggle (§4.2).
data Holder
  = Open
  | Controlled Faction
  | Unstable
  deriving (Eq, Ord, Show)

data RegionState = RegionState
  { followers :: Pool
  , holder :: Holder
  }
  deriving (Eq, Show)

-- ---------------------------------------------------------------------------
-- Cards

-- | Action cards (§6) and cunning action cards (§7).
data Card
  = ScottishSupport
  | WelshSupport
  | EnglishSupport
  | Assemble
  | Negotiate
  | Manoeuvre
  | Outmanoeuvre
  | Spy
  | Ambush
  | March
  | Plot
  | Aid
  | Influence
  | Dispute
  | Edict
  | Resist
  | Quell
  | Suppress
  | Muster
  deriving (Eq, Ord, Show, Read, Enum, Bounded)

-- | The eight cards each player is dealt (§3 step 6).
basicHand :: [Card]
basicHand =
  [ ScottishSupport
  , WelshSupport
  , EnglishSupport
  , Negotiate
  , Manoeuvre
  , Outmanoeuvre
  , Assemble
  , Assemble
  ]

-- | Removed from each hand in the advanced game (§3.1).
supportCards :: [Card]
supportCards = [ScottishSupport, WelshSupport, EnglishSupport]

-- | The twelve cunning action cards (§7).
cunningCards :: [Card]
cunningCards = [Spy .. Muster]

-- ---------------------------------------------------------------------------
-- Region-card track

-- | A numbered space around the board, 1 to 8 (§2.1).
type Slot = Int

data RegionCard = RegionCard
  { rcRegion :: Region
  , rcFaceUp :: Bool
  , rcNegotiated :: Bool
  -- ^ Carries a negotiation disc (§6.5).
  }
  deriving (Eq, Show)

-- ---------------------------------------------------------------------------
-- Players

-- | A player's seat. Seats are numbered from 0 in clockwise order, so seat
-- order is turn order (§4.1).
newtype Seat = Seat Int
  deriving (Eq, Ord, Show)

seats :: Int -> [Seat]
seats n = map Seat [0 .. n - 1]

-- | In a four-player game the player sitting opposite is the teammate (§8.1).
teammate :: Int -> Seat -> Maybe Seat
teammate 4 (Seat s) = Just (Seat ((s + 2) `mod` 4))
teammate _ _ = Nothing

-- ---------------------------------------------------------------------------
-- Game state

data Mode = Basic | Advanced
  deriving (Eq, Show, Read)

-- | How the game ended (§5.1).
data Ending = Invasion | Coronation
  deriving (Eq, Show)

data GameState = GameState
  { numPlayers :: Int
  , mode :: Mode
  , regions :: Map Region RegionState
  , supply :: Pool
  , courts :: Map Seat Pool
  , hands :: Map Seat [Card]
  , discards :: Map Seat [Card]
  -- ^ Most recent card first. Only the head is visible to others (§4.3).
  , track :: Map Slot RegionCard
  , negotiationDiscs :: Map Seat Int
  , toAct :: Seat
  , passStreak :: Int
  -- ^ Consecutive passes (§4.1).
  , actionsTaken :: Int
  -- ^ Number of actions taken so far in the game.
  , lastPlayedAt :: Map Seat Int
  -- ^ For each seat, the value of 'actionsTaken' after its most recent
  -- action. Used by the last tiebreak of each ending (§5.2; §5.3 as
  -- clarified by the designer, rules D1).
  , lastAction :: Maybe LastAction
  -- ^ The most recent action. Passes and power struggles are not actions.
  -- Used by the anti-undo rule (§6.6, §6.7).
  , ended :: Maybe Ending
  }
  deriving (Eq, Show)

-- | All followers in regions.
followersOnBoard :: GameState -> Pool
followersOnBoard = foldr (poolUnion . followers) emptyPool . Map.elems . regions

-- | Followers in regions, the supply and every court. Constant through a game.
followerTotal :: GameState -> Int
followerTotal g =
  total (followersOnBoard g)
    + total (supply g)
    + sum (map total (Map.elems (courts g)))

-- ---------------------------------------------------------------------------
-- Moves

-- | The resolved effect of an action card: every choice the card asks for.
data Effect
  = NoEffect
  -- ^ The card could not be resolved at all (§4.5).
  | PlaceFollowers [(Region, Faction)]
  -- ^ Followers placed from the supply. Sorted.
  | SwapRegionCards Slot Slot (Maybe Region)
  -- ^ Negotiate (§6.5): swap the cards in two spaces (lower space first),
  -- and put the negotiation disc on the card for this region, which is one
  -- of the two. 'Nothing' if the player has no disc left (house ruling C4).
  | SwapFollowers (Region, [Faction]) (Region, [Faction])
  -- ^ Manoeuvre and Outmanoeuvre (§6.6, §6.7), and the cunning swaps
  -- Influence, Dispute and Edict (§7.6–§7.8). The followers listed for the
  -- first region move to the second, and those listed for the second move
  -- to the first. Factions are sorted.
  | MoveFollowers Region Region [Faction]
  -- ^ March (§7.3): these followers move from the first region to the
  -- second. Sorted.
  | Adjust [Change]
  -- ^ Followers placed from and returned to the supply, in the order the
  -- card gives: Ambush, Quell, Suppress and Muster (§7.2, §7.10–§7.12).
  | Copy Card Effect
  -- ^ Spy (§7.1): the card copied from the top of another player's discard
  -- pile, and how its effect was resolved.
  deriving (Eq, Ord, Show)

-- | One follower placed from the supply into a region, or returned from a
-- region to the supply.
data Change
  = Put Region Faction
  | Take Region Faction
  deriving (Eq, Ord, Show)

-- | The card an action counts as, and its effect. Spy counts as an exact copy
-- of the card it copies (§7.1).
effective :: Card -> Effect -> (Card, Effect)
effective _ (Copy c e) = effective c e
effective c e = (c, e)

-- | The follower summoned to court after an action (§4.4). 'Nothing' only
-- when no region has a follower to take (house ruling C3).
type Summon = Maybe (Region, Faction)

data Move
  = Pass
  | Play Card Effect Summon
  deriving (Eq, Ord, Show)

data LastAction = LastAction
  { laSeat :: Seat
  , laCard :: Card
  , laEffect :: Effect
  }
  deriving (Eq, Show)
