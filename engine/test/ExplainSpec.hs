module ExplainSpec (spec) where

import Data.List (intercalate, isSuffixOf)
import Fixtures
import KingIsDead
import System.Random (mkStdGen)
import Test.Hspec
import Test.QuickCheck hiding (total)

-- | A finished random game. Odd seeds play the advanced game.
finishedGame :: Int -> Int -> GameState
finishedGame players seed =
  last (playBots (replicate players RandomBot) (mkStdGen seed) (setUp players mode' seed))
  where
    mode' = if odd seed then Advanced else Basic

-- | The sentence that should end the explanation, from 'score' itself.
expectedEnding :: GameState -> GameResult -> String
expectedEnding g r = case map (\(Seat i) -> show (i + 1)) (resultWinners r) of
  [w] -> "Seat " <> w <> " wins."
  ws
    | numPlayers g == 4 && length ws == 2 -> "Seats " <> joined ws <> " win."
    | otherwise -> "share the win."
  where
    joined ws = intercalate ", " (init ws) <> " and " <> last ws

spec :: Spec
spec = do
  it "says nothing while the game goes on" $
    explainResult (setUp 3 Basic 1) `shouldBe` []

  it "ends by naming the winners that scoring found" $
    property $ \seed -> forAll (elements [2, 3, 4]) $ \players ->
      let g = finishedGame players seed
       in case (score g, explainResult g) of
            (Just r, lines'@(_ : _)) ->
              counterexample (unlines lines') (expectedEnding g r `isSuffixOf` last lines')
            other -> counterexample (show (fmap resultWinners (fst other))) False

  it "explains an invasion by complete sets" $ do
    let g = head' [s | seed <- [1 ..], let s = finishedGame 3 seed, ended s == Just Invasion]
    explainResult g `shouldSatisfy` any (\l -> "Complete sets:" `elem` take 1 (words' l))

  it "explains a coronation by faction power" $ do
    let g = head' [s | seed <- [1 ..], let s = finishedGame 3 seed, ended s == Just Coronation]
    explainResult g `shouldSatisfy` any (\l -> take 10 l == "Power afte")
  where
    head' (x : _) = x
    head' [] = error "no such game"
    words' l = [unwords (take 2 (words l))]
