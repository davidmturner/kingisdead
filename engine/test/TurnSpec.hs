module TurnSpec (spec) where

import Data.Map.Strict qualified as Map
import Fixtures
import KingIsDead
import System.Random (mkStdGen)
import Test.Hspec
import Test.QuickCheck hiding (total)

base :: GameState
base = withTrack allRegions (setUp 3 Basic 3)

-- | An Assemble play putting all three followers in Warwick, then summoning
-- the first follower found.
assembleInWarwick :: GameState -> Move
assembleInWarwick g =
  let e = PlaceFollowers [(Warwick, f) | f <- allFactions]
      s = firstSummon (applyEffect (toAct g) e g)
   in Play Assemble e s

spec :: Spec
spec = do
  describe "passing (§4.1)" $ do
    it "moves play to the next seat clockwise" $ do
      let g = apply Pass base
      toAct g `shouldBe` Seat 1
      passStreak g `shouldBe` 1

    it "resolves a power struggle once every player has passed in sequence" $ do
      let g = apply Pass (apply Pass (apply Pass base))
      fmap rcFaceUp (Map.lookup 1 (track g)) `shouldBe` Just False
      passStreak g `shouldBe` 0

    it "continues with the next player after a struggle (§4.2 step 6)" $
      toAct (apply Pass (apply Pass (apply Pass base))) `shouldBe` Seat 0

    it "needs every player to pass again before the next struggle" $ do
      let g = apply Pass (apply Pass (apply Pass (apply Pass base)))
      contestedRegion g `shouldBe` Just Strathclyde

    it "starts the count again when someone takes an action" $ do
      let g1 = apply Pass (apply Pass base)
          g2 = apply (assembleInWarwick g1) g1
          g3 = apply Pass (apply Pass g2)
      contestedRegion g3 `shouldBe` Just Moray
      contestedRegion (apply Pass g3) `shouldBe` Just Strathclyde

    it "is always allowed, even with cards in hand" $
      Pass `elem` legalMoves base

  describe "taking an action (§4.3)" $ do
    let move = assembleInWarwick base
        g = apply move base

    it "removes one copy of the card from the hand" $
      length (filter (== Assemble) (hands g Map.! Seat 0)) `shouldBe` 1

    it "puts the card on top of the player's discard pile" $
      discards g Map.! Seat 0 `shouldBe` [Assemble]

    it "records the action for the tiebreaks and the anti-undo rule" $ do
      actionsTaken g `shouldBe` 1
      lastPlayedAt g `shouldBe` Map.fromList [(Seat 0, 1)]
      fmap laCard (lastAction g) `shouldBe` Just Assemble

    it "passes play to the next seat" $
      toAct g `shouldBe` Seat 1

    it "cannot play a card that is not in hand" $
      applyMove (Play Negotiate NoEffect Nothing) (withHands [[Assemble], [], []] base)
        `shouldBe` Left (IllegalPlay Negotiate NoEffect)

    it "cannot resolve a card in a way the card does not allow" $ do
      let e = PlaceFollowers [(Moray, Scots), (Moray, Scots)]
      applyMove (Play ScottishSupport e (Just (Devon, Scots))) base
        `shouldBe` Left (IllegalPlay ScottishSupport e)

  describe "summoning (§4.4)" $ do
    it "moves the chosen follower from its region to the player's court" $ do
      let e = PlaceFollowers [(Warwick, f) | f <- allFactions]
          inWarwick = count Welsh (followersIn Warwick (applyEffect (Seat 0) e base))
          g = apply (Play Assemble e (Just (Warwick, Welsh))) base
      count Welsh (followersIn Warwick g) `shouldBe` inWarwick - 1
      count Welsh (courts g Map.! Seat 0) `shouldBe` count Welsh (courts base Map.! Seat 0) + 1

    it "is required: skipping it is illegal while any region has followers" $
      applyMove (Play Assemble (PlaceFollowers [(Warwick, f) | f <- allFactions]) Nothing) base
        `shouldBe` Left (IllegalSummon Nothing)

    it "cannot take a follower from a region that has none of that faction" $ do
      let g = withRegion Devon [] base
          e = PlaceFollowers [(Warwick, f) | f <- allFactions]
      applyMove (Play Assemble e (Just (Devon, Scots))) g
        `shouldBe` Left (IllegalSummon (Just (Devon, Scots)))

    it "is skipped when no region has a follower (house ruling C3, D4)" $ do
      let empty = foldr (\r -> withRegion r []) (withSupply [] base) allRegions
      summonOptions empty `shouldBe` [Nothing]
      fmap toAct (applyMove (Play Assemble NoEffect Nothing) empty) `shouldBe` Right (Seat 1)

  describe "the end of the game" $ do
    it "offers no moves once the game has ended" $
      legalMoves base {ended = Just Invasion} `shouldBe` []

    it "rejects any move once the game has ended" $
      applyMove Pass base {ended = Just Coronation} `shouldBe` Left GameOver

  describe "random games" $ do
    it "always end, applying only legal moves" $
      property $ \seed n ->
        let players = 2 + (abs n `mod` 3)
            states = randomGame (mkStdGen seed) (setUp players Basic seed)
         in ended (last states) =/= Nothing

    it "keep every follower accounted for" $
      property $ \seed ->
        let g0 = setUp 4 Basic seed
         in conjoin [followerTotal s === followerTotal g0 | s <- randomGame (mkStdGen seed) g0]

    it "never let a player take more than eight actions" $
      property $ \seed ->
        let states = randomGame (mkStdGen seed) (setUp 2 Basic seed)
         in actionsTaken (last states) <= 16
