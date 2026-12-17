module SwapSpec (spec) where

import Data.Map.Strict qualified as Map
import Fixtures
import KingIsDead
import Test.Hspec

base :: GameState
base = withTrack allRegions (setUp 3 Basic 9)

-- | A board where only the listed regions hold followers.
board :: [(Region, [(Faction, Int)])] -> GameState
board rs = foldr (\(r, fs) -> withRegion r fs) cleared rs
  where
    cleared = foldr (\r -> withRegion r []) base allRegions

-- | Play a card with an effect and summon a follower of this faction from
-- this region. Tests summon from a region the swap does not touch.
playAs :: Card -> Effect -> (Region, Faction) -> GameState -> GameState
playAs c e s = apply (Play c e (Just s))

spec :: Spec
spec = do
  describe "Negotiate (§6.5)" $ do
    it "swaps two face-up cards and puts the player's disc on one of them" $ do
      let g = playAs Negotiate (SwapRegionCards 1 3 (Just Moray)) (firstOf base) base
      map rcRegion (Map.elems (track g)) `shouldBe` [Lancaster, Strathclyde, Moray, Northumbria, Gwynedd, Warwick, Essex, Devon]
      fmap rcNegotiated (Map.lookup 3 (track g)) `shouldBe` Just True
      fmap rcNegotiated (Map.lookup 1 (track g)) `shouldBe` Just False
      negotiationDiscs g Map.! Seat 0 `shouldBe` 0

    it "offers every pair of eligible cards, with the disc on either" $
      length (cardEffects Negotiate base) `shouldBe` 28 * 2

    it "can swap the contested card" $
      SwapRegionCards 1 2 (Just Moray) `elem` cardEffects Negotiate base

    it "cannot swap a face-down card or one with a negotiation disc" $ do
      let g =
            base
              { track =
                  Map.adjust (\c -> c {rcFaceUp = False}) 1
                    (Map.adjust (\c -> c {rcNegotiated = True}) 2 (track base))
              }
          slots = concat [[a, b] | SwapRegionCards a b _ <- cardEffects Negotiate g]
      any (`elem` [1, 2]) slots `shouldBe` False

    it "has no effect with fewer than two eligible cards" $ do
      let g = base {track = Map.map (\c -> c {rcFaceUp = rcRegion c == Devon}) (track base)}
      cardEffects Negotiate g `shouldBe` [NoEffect]

    it "still swaps without placing a disc if the player has none (house ruling C4, D5)" $ do
      let g = base {negotiationDiscs = Map.insert (Seat 0) 0 (negotiationDiscs base)}
      [d | SwapRegionCards _ _ d <- cardEffects Negotiate g] `shouldSatisfy` all (== Nothing)
      length (cardEffects Negotiate g) `shouldBe` 28

  describe "Manoeuvre (§6.6)" $ do
    let g = board [(Moray, [(Scots, 1)]), (Devon, [(Welsh, 1), (English, 1)])]

    it "swaps a follower with one in any other region, bordering or not" $
      cardEffects Manoeuvre g
        `shouldMatchList` [ SwapFollowers (Moray, [Scots]) (Devon, [Welsh])
                          , SwapFollowers (Moray, [Scots]) (Devon, [English])
                          ]

    it "allows swapping followers of the same faction" $
      SwapFollowers (Moray, [Scots]) (Devon, [Scots])
        `elem` cardEffects Manoeuvre (board [(Moray, [(Scots, 1)]), (Devon, [(Scots, 1)])])

    it "must swap when a swap is possible" $
      NoEffect `notElem` cardEffects Manoeuvre g

    it "has no effect when only one region has followers" $
      cardEffects Manoeuvre (board [(Devon, [(Welsh, 3)])]) `shouldBe` [NoEffect]

    describe "anti-undo" $ do
      -- Lancaster holds spare followers to summon from.
      let start = board [(Moray, [(Scots, 1)]), (Devon, [(Welsh, 1), (English, 1)]), (Lancaster, [(Scots, 5)])]
          spare = (Lancaster, Scots)
          swap = SwapFollowers (Moray, [Scots]) (Devon, [Welsh])
          reverseSwap = SwapFollowers (Moray, [Welsh]) (Devon, [Scots])
          afterSwap = playAs Manoeuvre swap spare start

      it "stops the next player from undoing another player's Manoeuvre" $
        reverseSwap `notElem` cardEffects Manoeuvre afterSwap

      it "still allows other swaps of the same followers (D6)" $
        cardEffects Manoeuvre afterSwap `shouldContain` [SwapFollowers (Moray, [Welsh]) (Devon, [English])]

      it "does not count passes or power struggles as actions in between" $
        reverseSwap `notElem` cardEffects Manoeuvre (apply Pass afterSwap)

      it "allows the undo once another action has been taken" $ do
        let later = playAs Assemble NoEffect spare (afterSwap {supply = emptyPool})
        reverseSwap `elem` cardEffects Manoeuvre later

      it "lets a player undo their own Manoeuvre" $ do
        let own = afterSwap {toAct = Seat 0}
        reverseSwap `elem` cardEffects Manoeuvre own

      it "does not stop an Outmanoeuvre from reversing a Manoeuvre" $ do
        let h =
              playAs
                Manoeuvre
                (SwapFollowers (Moray, [Scots]) (Strathclyde, [Welsh]))
                (Devon, Scots)
                (board [(Moray, [(Scots, 1)]), (Strathclyde, [(Welsh, 1)]), (Devon, [(Scots, 5)])])
        -- Moray now holds the Welsh follower and Strathclyde the Scot.
        cardEffects Outmanoeuvre h `shouldBe` [SwapFollowers (Moray, [Welsh]) (Strathclyde, [Scots])]

  describe "Outmanoeuvre (§6.7)" $ do
    it "swaps a follower with two followers in a bordering region" $
      cardEffects Outmanoeuvre (board [(Moray, [(Scots, 1)]), (Strathclyde, [(Welsh, 1), (English, 1)])])
        `shouldBe` [SwapFollowers (Moray, [Scots]) (Strathclyde, [Welsh, English])]

    it "only swaps with a bordering region" $
      cardEffects Outmanoeuvre (board [(Moray, [(Scots, 1)]), (Devon, [(Welsh, 2)])]) `shouldBe` [NoEffect]

    it "must make a full swap if one is possible anywhere (D7)" $ do
      let g = board [(Moray, [(Scots, 1)]), (Strathclyde, [(Welsh, 2)]), (Devon, [(English, 1)]), (Essex, [(Scots, 1)])]
      cardEffects Outmanoeuvre g `shouldBe` [SwapFollowers (Moray, [Scots]) (Strathclyde, [Welsh, Welsh])]

    it "falls back to one-for-one with a bordering region" $
      cardEffects Outmanoeuvre (board [(Devon, [(English, 1)]), (Essex, [(Scots, 1)])])
        `shouldBe` [SwapFollowers (Essex, [Scots]) (Devon, [English])]

    it "has no effect with no bordering followers" $
      cardEffects Outmanoeuvre (board [(Moray, [(Scots, 3)]), (Devon, [(Welsh, 3)])]) `shouldBe` [NoEffect]

    describe "anti-undo" $ do
      let g = board [(Moray, [(Scots, 1)]), (Strathclyde, [(Welsh, 2), (English, 1)]), (Devon, [(Scots, 5)])]
          afterSwap = playAs Outmanoeuvre (SwapFollowers (Moray, [Scots]) (Strathclyde, [Welsh, Welsh])) (Devon, Scots) g

      it "stops the exact reverse" $
        SwapFollowers (Strathclyde, [Scots]) (Moray, [Welsh, Welsh])
          `notElem` cardEffects Outmanoeuvre afterSwap

      it "allows a 2-for-1 that moves one follower back and another as well (D6)" $
        cardEffects Outmanoeuvre afterSwap
          `shouldContain` [SwapFollowers (Strathclyde, [English]) (Moray, [Welsh, Welsh])]

  describe "applying swaps" $
    it "moves followers both ways" $ do
      let g = board [(Moray, [(Scots, 1)]), (Strathclyde, [(Welsh, 2)])]
          swapped = applyEffect (Seat 0) (SwapFollowers (Moray, [Scots]) (Strathclyde, [Welsh, Welsh])) g
      followersIn Moray swapped `shouldBe` poolFromList [(Welsh, 2)]
      followersIn Strathclyde swapped `shouldBe` poolFromList [(Scots, 1)]

-- | The first follower found, for tests where the summon does not matter.
firstOf :: GameState -> (Region, Faction)
firstOf g = case firstSummon g of
  Just s -> s
  Nothing -> error "no follower on the board"
