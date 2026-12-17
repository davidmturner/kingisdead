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

-- | The legal ways to resolve a card. Empty only for cards the engine cannot
-- play yet.
cardEffects :: Card -> GameState -> [Effect]
cardEffects card g = case card of
  ScottishSupport -> support Scots g
  WelshSupport -> support Welsh g
  EnglishSupport -> support English g
  Assemble -> assemble g
  Negotiate -> negotiate g
  Manoeuvre -> manoeuvre g
  Outmanoeuvre -> outmanoeuvre g
  -- Not yet implemented: the cunning actions (advanced game).
  _ -> []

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
-- not count as actions.
isUndo :: Card -> GameState -> Effect -> Bool
isUndo card g effect = case lastAction g of
  Just la ->
    laCard la == card
      && laSeat la /= toAct g
      && card `elem` [Manoeuvre, Outmanoeuvre]
      && movement effect == Map.map negate (movement (laEffect la))
  Nothing -> False

-- | The net change a swap makes to each region's followers.
movement :: Effect -> Map.Map (Region, Faction) Int
movement (SwapFollowers (a, fromA) (b, fromB)) =
  Map.filter (/= 0) . Map.fromListWith (+) $
    concat [[((a, f), -1), ((b, f), 1)] | f <- fromA]
      <> concat [[((b, f), -1), ((a, f), 1)] | f <- fromB]
movement _ = Map.empty
