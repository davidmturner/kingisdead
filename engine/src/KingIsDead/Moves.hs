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
  -- Not yet implemented: Negotiate, Manoeuvre, Outmanoeuvre, and the cunning
  -- actions (advanced game).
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
