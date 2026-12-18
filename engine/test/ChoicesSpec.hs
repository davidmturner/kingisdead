module ChoicesSpec (spec) where

import Data.List (nub)
import Fixtures
import KingIsDead
import System.Random (mkStdGen, uniformR)
import Test.Hspec
import Test.QuickCheck hiding (total)

-- | A state part-way through a random game. Odd seeds play the advanced game.
midGame :: Int -> Int -> GameState
midGame seed depth =
  let mode' = if odd seed then Advanced else Basic
      states = playBots [RandomBot, RandomBot, RandomBot] (mkStdGen seed) (setUp 3 mode' seed)
   in states !! min depth (length states - 1)

spec :: Spec
spec = do
  it "gives every legal move a different sequence of choices" $
    property $ \seed (NonNegative d) ->
      let ms = legalMoves (midGame seed (d `mod` 30))
       in length (nub (map moveSteps ms)) === length ms

  it "offers each step of any legal move, and completes it at the end" $
    property $ \seed (NonNegative d) ->
      let g = midGame seed (d `mod` 30)
          ms = legalMoves g
       in not (null ms) ==>
            let (i, _) = uniformR (0, length ms - 1) (mkStdGen seed)
                m = ms !! i
                steps = moveSteps m
                prefixes = [take k steps | k <- [0 .. length steps - 1]]
             in conjoin [steps !! k `elem` nextChoices g p | (k, p) <- zip [0 ..] prefixes]
                  .&&. completeMove g steps === Just m

  it "starts with pass and the cards in hand" $ do
    let g = setUp 3 Basic 1
    nextChoices g []
      `shouldMatchList` (ChoosePass : map ChooseCard (nub basicHand))

  it "describes followers with the right article" $ do
    aFollower English `shouldBe` "an English follower"
    aFollower Welsh `shouldBe` "a Welsh follower"

  it "words a summon as an instruction" $ do
    describeStep (ChooseSummon (Just (Moray, English))) `shouldBe` "Summon an English follower from Moray"
    describeStep (ChooseSummon Nothing) `shouldBe` "No follower is left to summon"
