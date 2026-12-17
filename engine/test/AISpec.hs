module AISpec (spec) where

import Data.Maybe (isJust)
import Fixtures
import KingIsDead
import System.Random (mkStdGen)
import Test.Hspec
import Test.QuickCheck hiding (total)

-- | Play a game with these bots and check every move against the rules.
checkedGame :: [Bot] -> Int -> Either MoveError GameState
checkedGame bots seed = go (mkStdGen seed) (setUp (length bots) Basic seed)
  where
    go gen g = case botMove (bots !! s) g gen of
      Nothing -> Right g
      Just (m, gen') -> applyMove m g >>= go gen'
      where
        Seat s = toAct g

winsFor :: Seat -> [Bot] -> [Int] -> Int
winsFor seat bots seeds =
  length
    [ ()
    | seed <- seeds
    , let final = last (playBots bots (mkStdGen seed) (setUp (length bots) Basic seed))
    , Just r <- [score final]
    , resultWinners r == [seat]
    ]

spec :: Spec
spec = do
  describe "random player" $ do
    it "only makes legal moves, and always finishes the game" $
      property $ \seed ->
        fmap (isJust . ended) (checkedGame [RandomBot, RandomBot, RandomBot] seed) === Right True

    it "makes no move once the game has ended" $
      randomMove (setUp 2 Basic 1) {ended = Just Invasion} (mkStdGen 1) `shouldSatisfy` not . isJust

  describe "greedy player" $ do
    it "only makes legal moves, and always finishes the game" $
      mapM_ (\seed -> fmap (isJust . ended) (checkedGame [GreedyBot, RandomBot] seed) `shouldBe` Right True) [1 .. 5 :: Int]

    it "beats the random player more often than not (fixed seeds, smoke test)" $ do
      let asFirst = winsFor (Seat 0) [GreedyBot, RandomBot] [1 .. 10]
          asSecond = winsFor (Seat 1) [RandomBot, GreedyBot] [11 .. 20]
      asFirst + asSecond `shouldSatisfy` (> 10)

  describe "evaluation" $ do
    it "scores a won game above any unfinished position" $ do
      let g = withCourts [[(Welsh, 5)], [(Welsh, 1)]] (resolvedAs [(Moray, Unstable), (Gwynedd, Unstable), (Essex, Unstable)] (setUp 2 Basic 1))
      evaluate (Seat 0) g `shouldSatisfy` (> 100)

    it "keeps invasion risk between 0 and 1" $
      property $ \seed ->
        let r = invasionRisk (setUp 3 Basic seed) in r >= 0 && r <= 1
