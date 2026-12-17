-- | Power struggles (§4.2) and the game-end trigger (§5.1).
module KingIsDead.Struggle
  ( contestedSlot
  , contestedRegion
  , StruggleResult (..)
  , resolveStruggle
  , instabilityOnBoard
  , checkEnd
  ) where

import Data.Map.Strict qualified as Map
import KingIsDead.Types

-- | The face-up region card in the lowest-numbered space (§4.2 step 1).
contestedSlot :: GameState -> Maybe Slot
contestedSlot g =
  case [s | (s, c) <- Map.toAscList (track g), rcFaceUp c] of
    (s : _) -> Just s
    [] -> Nothing

contestedRegion :: GameState -> Maybe Region
contestedRegion g = do
  s <- contestedSlot g
  rcRegion <$> Map.lookup s (track g)

data StruggleResult = StruggleResult
  { struggleRegion :: Region
  , struggleOutcome :: Holder
  }
  deriving (Eq, Show)

-- | Resolve the power struggle in the contested region (§4.2), then check
-- whether the game has ended (§5.1).
--
-- This does not change whose turn it is. After a struggle, play continues
-- with the next player (§4.2 step 6); the turn logic handles that.
--
-- Returns 'Nothing' if the game has already ended or no region is left.
resolveStruggle :: GameState -> Maybe (StruggleResult, GameState)
resolveStruggle g
  | Just _ <- ended g = Nothing
  | otherwise = do
      slot <- contestedSlot g
      card <- Map.lookup slot (track g)
      let r = rcRegion card
      rs <- Map.lookup r (regions g)
      let pool = followers rs
          outcome = winnerOf pool
          g' =
            checkEnd
              g
                { regions = Map.insert r (RegionState emptyPool outcome) (regions g)
                , supply = poolUnion (supply g) pool
                , track = Map.insert slot card {rcFaceUp = False} (track g)
                , passStreak = 0
                }
      pure (StruggleResult r outcome, g')

-- | The faction with the most followers takes control. A tie between
-- factions, or no followers at all, makes the region unstable (§4.2 step 2).
winnerOf :: Pool -> Holder
winnerOf pool =
  case [f | (f, c) <- poolToList pool, c == best] of
    [f] | best > 0 -> Controlled f
    _ -> Unstable
  where
    best = maximum (map snd (poolToList pool))

-- | Instability discs on the board (the rest are in France).
instabilityOnBoard :: GameState -> Int
instabilityOnBoard g = length [() | rs <- Map.elems (regions g), holder rs == Unstable]

-- | Set 'ended' if the game is over (§5.1). Three instability discs on the
-- board end the game with an invasion at once. Otherwise, the game ends with
-- a coronation once all eight power struggles are resolved.
checkEnd :: GameState -> GameState
checkEnd g
  | Just _ <- ended g = g
  | instabilityOnBoard g >= 3 = g {ended = Just Invasion}
  | not (any rcFaceUp (Map.elems (track g))) = g {ended = Just Coronation}
  | otherwise = g
