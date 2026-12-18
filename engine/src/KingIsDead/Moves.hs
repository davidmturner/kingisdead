-- | Legal moves. This is the single source of truth for what a player may do:
-- humans pick from it step by step, computer players pick from it directly,
-- and 'KingIsDead.Apply.applyMove' rejects anything not in it.
module KingIsDead.Moves
  ( legalMoves
  , legalPlays
  , cardEffects
  , summonOptions
  , supportTargets
  , supportFaction
  , isUndo
  ) where

import Control.Monad (replicateM)
import Data.List (nub, sort)
import Data.Map.Strict qualified as Map
import KingIsDead.Board (bordering, homeRegion)
import KingIsDead.Effects
import KingIsDead.Types

-- | Every legal move for the seat to act. Empty once the game has ended.
legalMoves :: GameState -> [Move]
legalMoves g
  | Just _ <- ended g = []
  | otherwise =
      Pass
        : [ Play c e s
          | (c, e) <- legalPlays g
          , s <- summonOptions (applyEffect (toAct g) e g)
          ]

-- | Every card the seat to act may play, with each legal way to resolve it.
-- A card in hand can always be played, even if its effect can't be carried
-- out at all (§4.5).
legalPlays :: GameState -> [(Card, Effect)]
legalPlays g
  | Just _ <- ended g = []
  | otherwise =
      [ (c, e)
      | c <- nub (Map.findWithDefault [] (toAct g) (hands g))
      , e <- cardEffects c g
      ]

-- | The legal ways to resolve a card. Empty only for Plot, which can never be
-- played (§7.4).
cardEffects :: Card -> GameState -> [Effect]
cardEffects card g = case card of
  ScottishSupport -> support Scots g
  WelshSupport -> support Welsh g
  EnglishSupport -> support English g
  Assemble -> assemble g
  Negotiate -> negotiate g
  Manoeuvre -> manoeuvre g
  Outmanoeuvre -> outmanoeuvre g
  Spy -> spy g
  Ambush -> ambush g
  March -> march g
  Plot -> []
  Aid -> aid g
  Influence -> influence g
  Dispute -> dispute g
  Edict -> edict g
  Resist -> resist g
  Quell -> returnAndPlace Welsh g
  Suppress -> suppress g
  Muster -> returnAndPlace Scots g

-- | Followers a seat may summon after an action (§4.4): any follower in any
-- region, never from the supply. If no region has a follower, the summon is
-- skipped (house ruling C3, designer clarification D4).
summonOptions :: GameState -> [Summon]
summonOptions g =
  case [ (r, f)
       | (r, rs) <- Map.toList (regions g)
       , (f, n) <- poolToList (followers rs)
       , n > 0
       ] of
    [] -> [Nothing]
    xs -> map Just xs

-- ---------------------------------------------------------------------------
-- Support cards (§6.1–§6.3)

supportFaction :: Card -> Maybe Faction
supportFaction ScottishSupport = Just Scots
supportFaction WelshSupport = Just Welsh
supportFaction EnglishSupport = Just English
supportFaction _ = Nothing

-- | Regions a Support card for this faction may place into: regions bordering
-- a region holding the faction's control disc (house ruling C5), or, while
-- its home region has no disc, regions bordering the home region. A region
-- never borders itself (D9). Only regions without a disc qualify (§4.3).
supportTargets :: Faction -> GameState -> [Region]
supportTargets f g = sort (nub (filter isOpen candidates))
  where
    holderOf r = maybe Open holder (Map.lookup r (regions g))
    isOpen r = holderOf r == Open
    controlled = [r | r <- allRegions, holderOf r == Controlled f]
    fromHome = [homeRegion f | holderOf (homeRegion f) == Open]
    candidates = concatMap bordering (controlled <> fromHome)

-- | Two followers of the faction from the supply into one target region. With
-- fewer than two in the supply, as many as there are (§6.1). With no target
-- or no followers, the card has no effect (D8).
support :: Faction -> GameState -> [Effect]
support f g
  | n == 0 || null targets = [NoEffect]
  | otherwise = [PlaceFollowers (replicate n (r, f)) | r <- targets]
  where
    n = min 2 (count f (supply g))
    targets = supportTargets f g

-- ---------------------------------------------------------------------------
-- Assemble (§6.4)

-- | One follower of each faction from the supply into any region or regions.
-- A faction with none in the supply is skipped.
assemble :: GameState -> [Effect]
assemble g
  | null available || null open = [NoEffect]
  | otherwise =
      [ PlaceFollowers (sort (zip rs available))
      | rs <- replicateM (length available) open
      ]
  where
    available = [f | f <- allFactions, count f (supply g) > 0]
    open = openRegions g

-- ---------------------------------------------------------------------------
-- Negotiate (§6.5)

-- | Swap two face-up region cards that carry no negotiation disc, and put the
-- player's disc on one of them. With no disc left, the swap still happens
-- (house ruling C4, D5). Fewer than two eligible cards: no effect.
negotiate :: GameState -> [Effect]
negotiate g
  | length eligible < 2 = [NoEffect]
  | otherwise =
      [ SwapRegionCards s1 s2 disc
      | (s1, r1) <- eligible
      , (s2, r2) <- eligible
      , s1 < s2
      , disc <- if hasDisc then [Just r1, Just r2] else [Nothing]
      ]
  where
    eligible = [(s, rcRegion c) | (s, c) <- Map.toAscList (track g), rcFaceUp c, not (rcNegotiated c)]
    hasDisc = Map.findWithDefault 0 (toAct g) (negotiationDiscs g) > 0

-- ---------------------------------------------------------------------------
-- Manoeuvre (§6.6) and Outmanoeuvre (§6.7)

-- | Each faction present in each region, once.
occupied :: GameState -> [(Region, Faction)]
occupied g =
  [ (r, f)
  | (r, rs) <- Map.toList (regions g)
  , (f, n) <- poolToList (followers rs)
  , n > 0
  ]

-- | Swap a follower in one region with a follower in any other region. If a
-- swap is possible it must be made. Same-faction swaps are allowed.
manoeuvre :: GameState -> [Effect]
manoeuvre g = orNoEffect (allowed Manoeuvre g swaps)
  where
    cells = occupied g
    swaps =
      [ SwapFollowers (a, [x]) (b, [y])
      | (a, x) <- cells
      , (b, y) <- cells
      , a < b
      ]

-- | Swap a follower in one region with two followers in a bordering region.
-- If no such swap is possible, swap a follower with a single follower in a
-- bordering region instead (§6.7, D7).
outmanoeuvre :: GameState -> [Effect]
outmanoeuvre g = orNoEffect (if null full then single else full)
  where
    cells = occupied g
    pairsIn b =
      let pool = followersIn b g
       in [ [f1, f2]
          | f1 <- allFactions
          , f2 <- allFactions
          , f1 <= f2
          , if f1 == f2 then count f1 pool >= 2 else count f1 pool >= 1 && count f2 pool >= 1
          ]
    full =
      allowed Outmanoeuvre g
        [ SwapFollowers (a, [x]) (b, ys)
        | (a, x) <- cells
        , b <- bordering a
        , ys <- pairsIn b
        ]
    single =
      allowed Outmanoeuvre g
        [ SwapFollowers (a, [x]) (b, [y])
        | (a, x) <- cells
        , (b, y) <- cells
        , a < b
        , b `elem` bordering a
        ]

orNoEffect :: [Effect] -> [Effect]
orNoEffect [] = [NoEffect]
orNoEffect es = es

-- | Drop the swaps the anti-undo rule forbids.
allowed :: Card -> GameState -> [Effect] -> [Effect]
allowed card g = filter (not . isUndo card g)

-- | Whether playing this card with this effect would undo another player's
-- Manoeuvre or Outmanoeuvre: the previous action was the same card, played by
-- someone else, and this swap restores the board as it was before it
-- (§6.6, §6.7, house ruling C6, D6). Passes and power struggles in between do
-- not count as actions. A Spy copying one of these cards counts as that card,
-- both as the earlier action and as the undoing one (house ruling C12).
isUndo :: Card -> GameState -> Effect -> Bool
isUndo card g effect = case lastAction g of
  Just la ->
    let (prevCard, prevEffect) = effective (laCard la) (laEffect la)
     in prevCard == card
          && laSeat la /= toAct g
          && card `elem` [Manoeuvre, Outmanoeuvre]
          && movement effect == Map.map negate (movement prevEffect)
  Nothing -> False

-- | The net change a swap makes to each region's followers.
movement :: Effect -> Map.Map (Region, Faction) Int
movement (SwapFollowers (a, fromA) (b, fromB)) =
  Map.filter (/= 0) . Map.fromListWith (+) $
    concat [[((a, f), -1), ((b, f), 1)] | f <- fromA]
      <> concat [[((b, f), -1), ((a, f), 1)] | f <- fromB]
movement _ = Map.empty

-- ---------------------------------------------------------------------------
-- Cunning action cards (§7)

-- | The largest groups of up to @n@ followers, of the given factions, that the
-- pool can supply. Each group is sorted. With none available, one empty group.
draws :: Int -> [Faction] -> Pool -> [[Faction]]
draws n kinds pool = go k kinds
  where
    k = min n (sum [count f pool | f <- kinds])
    go 0 _ = [[]]
    go _ [] = []
    go m (f : fs) =
      [replicate i f <> rest | i <- [min m (count f pool), min m (count f pool) - 1 .. 0], rest <- go (m - i) fs]

-- | The first non-empty list, or no effect at all.
firstOf :: [[Effect]] -> [Effect]
firstOf tiers = case filter (not . null) tiers of
  (es : _) -> es
  [] -> [NoEffect]

others :: Faction -> [Faction]
others f = filter (/= f) allFactions

-- | Spy (§7.1): resolve the card on top of another player's discard pile, as
-- an exact copy. A Spy on top of a pile cannot be copied (house ruling C11).
-- Any eligible card may be chosen, even one that cannot be resolved in full
-- (house ruling C13).
spy :: GameState -> [Effect]
spy g = case tops of
  [] -> [NoEffect]
  cs -> [Copy c e | c <- cs, e <- cardEffects c g]
  where
    tops =
      nub
        [ c
        | (s, c : _) <- Map.toList (discards g)
        , s /= toAct g
        , c /= Spy
        ]

-- | Ambush (§7.2): two Scottish followers from the supply into a region, then
-- one follower from that region back to the supply. It must be done in a
-- region where all of it can be (D11). With no Scots in the supply, only the
-- return is possible.
ambush :: GameState -> [Effect]
ambush g
  | n > 0 =
      orNoEffect
        [ Adjust (replicate n (Put r Scots) <> [Take r f])
        | r <- openRegions g
        , f <- allFactions
        , count f (add Scots n (followersIn r g)) > 0
        ]
  | otherwise =
      orNoEffect
        [ Adjust [Take r f]
        | r <- openRegions g
        , f <- allFactions
        , count f (followersIn r g) > 0
        ]
  where
    n = min 2 (count Scots (supply g))

-- | March (§7.3): two followers from one region to a bordering region. If no
-- two can move, one; otherwise no effect.
march :: GameState -> [Effect]
march g = firstOf [moves 2, moves 1]
  where
    moves k =
      [ MoveFollowers a b fs
      | a <- allRegions
      , let pool = followersIn a g
      , total pool >= k
      , b <- bordering a
      , b `elem` openRegions g
      , fs <- draws k allFactions pool
      ]

-- | Aid (§7.5): two followers of the faction with the most in the supply into
-- any one region. A tie for the most lets the player choose.
aid :: GameState -> [Effect]
aid g
  | most == 0 = [NoEffect]
  | otherwise =
      orNoEffect
        [ PlaceFollowers (replicate (min 2 most) (r, f))
        | f <- allFactions
        , count f (supply g) == most
        , r <- openRegions g
        ]
  where
    most = maximum [count f (supply g) | f <- allFactions]

-- | A swap between two regions of @k@ followers of one faction for @m@
-- followers of other factions. Only bordering regions if @near@.
factionSwaps :: Faction -> Bool -> GameState -> (Int, Int) -> [Effect]
factionSwaps f near g (k, m) =
  [ SwapFollowers (a, replicate k f) (b, ys)
  | a <- allRegions
  , count f (followersIn a g) >= k
  , b <- if near then bordering a else filter (/= a) allRegions
  , ys <- draws m (others f) (followersIn b g)
  , length ys == m
  ]

-- | Influence (§7.6): one English follower for two non-English followers in
-- another region; if that is impossible, one for one.
influence :: GameState -> [Effect]
influence g = firstOf (map (factionSwaps English False g) [(1, 2), (1, 1)])

-- | Dispute (§7.7): a Welsh follower for a non-Welsh follower in another
-- region.
dispute :: GameState -> [Effect]
dispute g = firstOf [factionSwaps Welsh False g (1, 1)]

-- | Edict (§7.8): two Scottish followers for two non-Scottish followers in a
-- bordering region; then one for two or two for one; then one for one. Every
-- fallback is still between bordering regions (house ruling C14).
edict :: GameState -> [Effect]
edict g =
  firstOf
    [ factionSwaps Scots True g (2, 2)
    , factionSwaps Scots True g (1, 2) <> factionSwaps Scots True g (2, 1)
    , factionSwaps Scots True g (1, 1)
    ]

-- | Resist (§7.9): two non-Scottish followers from the supply into a region
-- that Scottish Support could reach.
resist :: GameState -> [Effect]
resist g = case draws 2 (others Scots) (supply g) of
  [[]] -> [NoEffect]
  groups ->
    orNoEffect
      [PlaceFollowers [(r, f) | f <- fs] | r <- supportTargets Scots g, fs <- groups]

-- | Quell (§7.10) and Muster (§7.12): return a follower of the faction from a
-- region its Support card could reach, then place two followers of any
-- faction from the supply into that region. A region with such a follower
-- must be chosen if there is one (D7); otherwise only the placing happens.
returnAndPlace :: Faction -> GameState -> [Effect]
returnAndPlace f g =
  firstOf
    [ [ Adjust (Take r f : [Put r x | x <- xs])
      | r <- withFaction
      , xs <- draws 2 allFactions (add f 1 (supply g))
      ]
    , [ Adjust [Put r x | x <- xs]
      | r <- targets
      , xs <- draws 2 allFactions (supply g)
      , not (null xs)
      ]
    ]
  where
    targets = supportTargets f g
    withFaction = [r | r <- targets, count f (followersIn r g) > 0]

-- | Suppress (§7.11): in a region English Support could reach, return an
-- English follower, then another follower, then place one follower from the
-- supply. The region where the most of this can be done must be chosen (D7).
-- The card skips the first return only if no such region has an English
-- follower, and skips both returns only if none has any follower.
suppress :: GameState -> [Effect]
suppress g =
  firstOf
    [ [ Adjust [Take r English, Take r y, Put r x]
      | r <- targets
      , let pool = followersIn r g
      , count English pool >= 1
      , y <- allFactions
      , count y (remove English 1 pool) > 0
      , x <- allFactions
      , count x (add y 1 (add English 1 (supply g))) > 0
      ]
    , [ Adjust [Take r English, Put r x]
      | r <- targets
      , count English (followersIn r g) >= 1
      , x <- allFactions
      , count x (add English 1 (supply g)) > 0
      ]
    , [ Adjust [Take r y, Put r x]
      | not (any (\r -> count English (followersIn r g) > 0) targets)
      , r <- targets
      , y <- allFactions
      , count y (followersIn r g) > 0
      , x <- allFactions
      , count x (add y 1 (supply g)) > 0
      ]
    , [ Adjust [Put r x]
      | r <- targets
      , x <- allFactions
      , count x (supply g) > 0
      ]
    ]
  where
    targets = supportTargets English g
