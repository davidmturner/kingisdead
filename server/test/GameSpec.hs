module GameSpec (spec) where

import Control.Concurrent (forkIO, threadDelay)
import Control.Concurrent.STM
import Data.Text qualified as Text
import KingIsDead
import KingIsDead.Server.Game
import KingIsDead.Server.Wire
import System.Timeout (timeout)
import Test.Hspec

newGameOf :: [PlayerKind] -> IO (TVar Game)
newGameOf players = do
  registry <- newRegistry
  createGame registry (NewGame players Basic (Just 3)) >>= either (fail . show) pure

-- | Play every seat as a human would: take the first legal move and send
-- its steps.
playHumansToEnd :: TVar Game -> IO Game
playHumansToEnd tv = do
  game <- readTVarIO tv
  let g = gameState game
  case (ended g, legalMoves g) of
    (Nothing, m : _) -> do
      result <- atomically (submitSteps tv (toAct g) (moveSteps m))
      either (fail . show) (const (playHumansToEnd tv)) result
    _ -> pure game

spec :: Spec
spec = do
  it "starts with the first seat to act and pass among the options" $ do
    game <- newGameOf [Human, Human] >>= readTVarIO
    toAct (gameState game) `shouldBe` Seat 0
    let labels r = [l | Option _ l <- crOptions r]
    fmap (elem "Pass" . labels) (choicesFor game (Seat 0) []) `shouldBe` Right True

  it "refuses choices from a seat whose turn it is not" $ do
    game <- newGameOf [Human, Human] >>= readTVarIO
    fmap crComplete (choicesFor game (Seat 1) []) `shouldBe` Left NotYourTurn

  it "refuses moves for a computer seat" $ do
    tv <- newGameOf [Computer GreedyBot, Human]
    result <- atomically (submitSteps tv (Seat 0) [ChoosePass])
    fmap gameVersion result `shouldBe` Left NotAHumanSeat

  it "refuses steps that are not a complete legal move" $ do
    tv <- newGameOf [Human, Human]
    result <- atomically (submitSteps tv (Seat 0) [ChooseCard Assemble])
    fmap gameVersion result `shouldBe` Left IllegalSteps

  it "plays a whole game from human choices, and logs the winner" $ do
    final <- newGameOf [Human, Human, Human] >>= playHumansToEnd
    ended (gameState final) `shouldSatisfy` (/= Nothing)
    gameVersion final `shouldBe` length (gameMoves final)
    map logText (take 1 (gameLog final)) `shouldSatisfy` all (\t -> "win" `Text.isInfixOf` t)

  it "lets computer players finish a game on their own" $ do
    tv <- newGameOf [Computer RandomBot, Computer GreedyBot]
    runComputers 0 tv
    final <- readTVarIO tv
    ended (gameState final) `shouldSatisfy` (/= Nothing)

  it "plays computer seats the same way each time from the same seed" $ do
    let play = do
          tv <- newGameOf [Computer GreedyBot, Computer RandomBot, Computer RandomBot]
          runComputers 0 tv
          gameMoves <$> readTVarIO tv
    a <- play
    b <- play
    a `shouldBe` b

  it "waits for the human, then moves again after them" $ do
    tv <- newGameOf [Computer GreedyBot, Human]
    _ <- forkIO (runComputers 0 tv)
    afterComputer <- timeout 5000000 (atomically (awaitVersion tv 0))
    fmap (toAct . gameState) afterComputer `shouldBe` Just (Seat 1)
    -- The computer must not move again while the human thinks.
    threadDelay 200000
    gameVersion <$> readTVarIO tv `shouldReturn` 1
    _ <- atomically (submitSteps tv (Seat 1) [ChoosePass])
    afterReply <- timeout 5000000 (atomically (awaitVersion tv 2))
    fmap gameVersion afterReply `shouldBe` Just 3
