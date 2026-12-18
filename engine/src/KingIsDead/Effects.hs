-- | Applying a card's resolved effect to the board. No legality checks: see
-- "KingIsDead.Moves" for what is legal.
module KingIsDead.Effects
  ( applyEffect
  , summonFollower
  , openRegions
  , followersIn
  ) where

import Data.Map.Strict qualified as Map
import KingIsDead.Types

-- | Regions without a control or instability disc. Followers may only be
-- placed or moved into these (§4.3).
openRegions :: GameState -> [Region]
openRegions g = [r | (r, rs) <- Map.toList (regions g), holder rs == Open]

followersIn :: Region -> GameState -> Pool
followersIn r g = maybe emptyPool followers (Map.lookup r (regions g))

onRegion :: Region -> (Pool -> Pool) -> GameState -> GameState
onRegion r f g =
  g {regions = Map.adjust (\rs -> rs {followers = f (followers rs)}) r (regions g)}

-- | Apply an effect played from this seat.
applyEffect :: Seat -> Effect -> GameState -> GameState
applyEffect seat effect g = case effect of
  NoEffect -> g
  PlaceFollowers ps -> foldl place g ps
  SwapFollowers (a, fromA) (b, fromB) ->
    moveAll b a fromB (moveAll a b fromA g)
  SwapRegionCards s1 s2 disc ->
    let t = track g
        swapped = case (Map.lookup s1 t, Map.lookup s2 t) of
          (Just c1, Just c2) -> Map.insert s1 c2 (Map.insert s2 c1 t)
          _ -> t
        marked = Map.map (\c -> if Just (rcRegion c) == disc then c {rcNegotiated = True} else c) swapped
        discs = case disc of
          Just _ -> Map.adjust (subtract 1) seat (negotiationDiscs g)
          Nothing -> negotiationDiscs g
     in g {track = marked, negotiationDiscs = discs}
  MoveFollowers a b fs -> moveAll a b fs g
  Adjust changes -> foldl change g changes
  Copy _ e -> applyEffect seat e g
  where
    place st (r, f) = onRegion r (add f 1) st {supply = remove f 1 (supply st)}
    change st (Put r f) = place st (r, f)
    change st (Take r f) = onRegion r (remove f 1) st {supply = add f 1 (supply st)}
    moveAll from to fs st = foldl (\st' f -> onRegion to (add f 1) (onRegion from (remove f 1) st')) st fs

-- | Move a follower from a region to a seat's court (§4.4).
summonFollower :: Seat -> Summon -> GameState -> GameState
summonFollower _ Nothing g = g
summonFollower seat (Just (r, f)) g =
  (onRegion r (remove f 1) g)
    { courts = Map.insertWith poolUnion seat (poolSingleton f) (courts g)
    }
