module StruggleSpec (spec) where

import Data.Map.Strict qualified as Map
import Fixtures
import KingIsDead
import Test.Hspec
import Test.QuickCheck hiding (total)

base :: GameState
base = withTrack allRegions (setUp 3 Basic 7)

struggle :: GameState -> (StruggleResult, GameState)
struggle g = maybe (error "no struggle") id (resolveStruggle g)

-- | Resolve struggles until the game ends.
playOut :: GameState -> [GameState]
playOut g = g : maybe [] (playOut . snd) (resolveStruggle g)

spec :: Spec
spec = do
  describe "contested region (§4.2 step 1)" $ do
    it "is the face-up card in the lowest-numbered space" $
      contestedRegion base `shouldBe` Just Moray

    it "moves to the next space once a struggle is resolved" $
      contestedRegion (snd (struggle base)) `shouldBe` Just Strathclyde

    it "counts a negotiated card that is still face up" $ do
      let g = base {track = Map.adjust (\c -> c {rcNegotiated = True}) 1 (track base)}
      contestedRegion g `shouldBe` Just Moray

  describe "outcome (§4.2 step 2)" $ do
    it "gives control to the faction with the most followers" $
      fst (struggle (withRegion Moray [(Scots, 1), (Welsh, 3)] base))
        `shouldBe` StruggleResult Moray (Controlled Welsh)

    it "makes a tie between factions unstable" $
      struggleOutcome (fst (struggle (withRegion Moray [(Scots, 2), (English, 2)] base)))
        `shouldBe` Unstable

    it "makes a tie for the most unstable even with a third faction present" $
      struggleOutcome (fst (struggle (withRegion Moray [(Scots, 2), (English, 2), (Welsh, 1)] base)))
        `shouldBe` Unstable

    it "makes a region with no followers unstable" $
      struggleOutcome (fst (struggle (withRegion Moray [] base))) `shouldBe` Unstable

  describe "afterwards (§4.2 steps 3 to 5)" $ do
    let start = withRegion Moray [(Scots, 3), (Welsh, 1)] base {passStreak = 3}
        resolved = snd (struggle start)

    it "returns all the region's followers to the supply" $ do
      followers (regions resolved Map.! Moray) `shouldBe` emptyPool
      count Scots (supply resolved) `shouldBe` count Scots (supply start) + 3
      count Welsh (supply resolved) `shouldBe` count Welsh (supply start) + 1

    it "flips the region card face down" $
      fmap rcFaceUp (Map.lookup 1 (track resolved)) `shouldBe` Just False

    it "resets the pass streak" $
      passStreak resolved `shouldBe` 0

    it "does not change whose turn it is (the turn logic does, §4.2 step 6)" $
      toAct resolved `shouldBe` toAct start

  describe "game end (§5.1)" $ do
    it "ends in an invasion as soon as the third instability disc is placed" $ do
      let g = foldr (\r -> withRegion r []) base [Moray, Strathclyde, Lancaster]
          states = playOut g
      map ended (take 4 states) `shouldBe` [Nothing, Nothing, Nothing, Just Invasion]
      length states `shouldBe` 4

    it "ends in a coronation once all eight struggles are resolved" $ do
      let g = foldr (\r -> withRegion r [(Scots, 1)]) base allRegions
          states = playOut g
      length states `shouldBe` 9
      ended (last states) `shouldBe` Just Coronation

    it "is an invasion, not a coronation, if the eighth struggle places the third disc" $ do
      let unstable = [Northumbria, Essex, Devon]
          g =
            foldr
              (\r -> withRegion r (if r `elem` unstable then [] else [(Welsh, 1)]))
              base
              allRegions
      ended (last (playOut g)) `shouldBe` Just Invasion

    it "resolves nothing more once the game has ended" $ do
      let g = base {ended = Just Invasion}
      resolveStruggle g `shouldBe` Nothing

  it "keeps every follower accounted for through a whole game" $
    property $ \seed ->
      let g = setUp 4 Basic seed
       in conjoin [followerTotal s === followerTotal g | s <- playOut g]
