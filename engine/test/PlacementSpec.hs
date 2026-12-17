module PlacementSpec (spec) where

import Data.List (nub)
import Fixtures
import KingIsDead
import Test.Hspec

base :: GameState
base = withTrack allRegions (setUp 3 Basic 5)

effectsOf :: Card -> GameState -> [Effect]
effectsOf = cardEffects

placedRegions :: [Effect] -> [Region]
placedRegions es = nub [r | PlaceFollowers ps <- es, (r, _) <- ps]

spec :: Spec
spec = do
  describe "Support cards (§6.1–§6.3)" $ do
    it "place around the home region while it has no disc" $ do
      supportTargets Scots base `shouldBe` [Strathclyde]
      supportTargets Welsh base `shouldBe` [Lancaster, Warwick, Devon]
      supportTargets English base `shouldBe` [Northumbria, Warwick, Devon]

    it "never place into the home region itself (D9)" $
      Moray `notElem` supportTargets Scots base

    it "place two followers of the faction into one region" $
      effectsOf WelshSupport base
        `shouldBe` [PlaceFollowers [(r, Welsh), (r, Welsh)] | r <- [Lancaster, Warwick, Devon]]

    it "place around a region the faction controls" $ do
      let g = withHolder Moray Unstable (withHolder Devon (Controlled Scots) base)
      supportTargets Scots g `shouldBe` [Gwynedd, Warwick, Essex]

    it "combine both while the home region is still open" $ do
      let g = withHolder Devon (Controlled Scots) base
      supportTargets Scots g `shouldBe` [Strathclyde, Gwynedd, Warwick, Essex]

    it "only count the faction's own control disc (house ruling C5)" $ do
      let g = withHolder Moray (Controlled Welsh) base
      supportTargets Scots g `shouldBe` []
      effectsOf ScottishSupport g `shouldBe` [NoEffect]

    it "never place into a region with a disc (§4.3)" $ do
      let g = withHolder Warwick Unstable (withHolder Lancaster (Controlled English) base)
      supportTargets Welsh g `shouldBe` [Devon]

    it "place only one follower if only one is in the supply" $
      effectsOf EnglishSupport (withSupply [(English, 1)] base)
        `shouldBe` [PlaceFollowers [(r, English)] | r <- [Northumbria, Warwick, Devon]]

    it "have no effect if the supply has none of the faction" $
      effectsOf EnglishSupport (withSupply [(Scots, 5)] base) `shouldBe` [NoEffect]

    it "can still be played with no effect, and a follower is still summoned (D8)" $ do
      let g = withHolder Moray (Controlled Welsh) base
          s = firstSummon g
      fmap toAct (applyMove (Play ScottishSupport NoEffect s) g) `shouldBe` Right (Seat 1)

  describe "Assemble (§6.4)" $ do
    it "places one follower of each faction, in any open regions" $ do
      let es = effectsOf Assemble base
      length es `shouldBe` 8 * 8 * 8
      PlaceFollowers [(Moray, Scots), (Moray, Welsh), (Devon, English)] `elem` es `shouldBe` True

    it "skips a faction with none in the supply" $ do
      let es = effectsOf Assemble (withSupply [(Scots, 3), (English, 1)] base)
      length es `shouldBe` 8 * 8
      all (placesOnly [Scots, English]) es `shouldBe` True

    it "never places into a region with a disc" $ do
      let g = withHolder Moray Unstable (withHolder Essex (Controlled English) base)
      placedRegions (effectsOf Assemble g) `shouldMatchList` [Strathclyde, Lancaster, Northumbria, Gwynedd, Warwick, Devon]

    it "has no effect with an empty supply" $
      effectsOf Assemble (withSupply [] base) `shouldBe` [NoEffect]

placesOnly :: [Faction] -> Effect -> Bool
placesOnly fs (PlaceFollowers ps) = map snd ps `elem` [fs, reverse fs]
placesOnly _ _ = False
