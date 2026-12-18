-- | Computer-player tournaments: many games, rotating who starts. Games run
-- in parallel, one per processor core.
module Tournament (runTournament) where

import Control.Concurrent (forkIO, getNumCapabilities)
import Control.Concurrent.MVar
import Control.Concurrent.QSem
import Control.DeepSeq (NFData, force)
import Control.Exception (bracket_)
import Control.Exception qualified as Exception
import Control.Monad (forM, forM_, when)
import Data.Char (toLower)
import Data.IORef
import Data.Map.Strict qualified as Map
import Data.Time.Clock (diffUTCTime, getCurrentTime)
import GHC.Generics (Generic)
import KingIsDead
import Options
import System.Exit (exitFailure)
import System.IO (hFlush, hPutStrLn, stderr, stdout)
import System.Random (mkStdGen)
import Text.Printf (printf)

parseBot :: String -> Maybe Bot
parseBot s = case map toLower s of
  "random" -> Just RandomBot
  "greedy" -> Just GreedyBot
  "mcts" -> Just MctsBot
  _ -> Nothing

-- | What one game contributes to the tally, by entrant number.
data Outcome = Outcome
  { oWins :: [(Int, Double)]
  , oCards :: [(Int, Int)]
  , oInvasion :: Bool
  }
  deriving (Generic)

instance NFData Outcome

playOne :: Mode -> [Bot] -> Int -> Int -> Either String Outcome
playOne mode' bots seed0 i = do
  let n = length bots
      lineup = take n (drop (i `mod` n) (cycle (zip [0 :: Int ..] bots)))
      entrant (Seat s) = fst (lineup !! s)
  g0 <- either (Left . show) Right (newGame (SetupOptions n mode' (Seat 0)) (mkStdGen (seed0 + i)))
  let final = last (playBots (map snd lineup) (mkStdGen (seed0 + i)) g0)
      winners = maybe [] resultWinners (score final)
      share = 1 / fromIntegral (max 1 (length winners))
      played s = 8 - length (Map.findWithDefault [] s (hands final))
  pure
    Outcome
      { oWins = [(entrant s, share) | s <- winners]
      , oCards = [(entrant s, played s) | s <- seats n]
      , oInvasion = ended final == Just Invasion
      }

runTournament :: [String] -> IO ()
runTournament args = do
  let names = positional args
      games = maybe 100 id (flagValue "--games" args) :: Int
      seed0 = maybe 1 id (flagValue "--seed" args) :: Int
  bots <- case traverse parseBot names of
    Just bs | length bs >= 2 && length bs <= 4 -> pure bs
    _ -> hPutStrLn stderr "Give 2 to 4 bots: random, greedy or mcts." >> exitFailure
  let n = length bots
  start <- getCurrentTime
  cores <- getNumCapabilities
  slots <- newQSem cores
  done <- newIORef (0 :: Int)
  -- Each game, the line-up rotates one seat, so every bot starts equally
  -- often. Points: 1 for a win, split evenly on a shared win.
  vars <- forM [0 .. games - 1] $ \i -> do
    var <- newEmptyMVar
    _ <- forkIO . bracket_ (waitQSem slots) (signalQSem slots) $ do
      o <- Exception.evaluate (force (playOne (gameMode args) bots seed0 i))
      k <- atomicModifyIORef' done (\d -> (d + 1, d + 1))
      when (k `mod` 10 == 0) $ putStr "." >> hFlush stdout
      putMVar var o
    pure var
  outcomes <- mapM takeMVar vars >>= either (\e -> hPutStrLn stderr e >> exitFailure) pure . sequence
  end <- getCurrentTime
  putStrLn ""
  let secs = realToFrac (diffUTCTime end start) :: Double
      wins = foldl' (\m (e, w) -> Map.insertWith (+) e w m) Map.empty (concatMap oWins outcomes)
      cards = foldl' (\m (e, c) -> Map.insertWith (+) e c m) Map.empty (concatMap oCards outcomes)
      invasions = length (filter oInvasion outcomes)
  printf "%d games, %d players, %.1fs on %d cores, %d ended in invasion\n" games n secs cores invasions
  forM_ (zip [0 :: Int ..] bots) $ \(i, b) -> do
    let w = Map.findWithDefault 0 i wins
        c = fromIntegral (Map.findWithDefault 0 i cards) / fromIntegral games :: Double
    printf "  entrant %d %-10s %6.1f wins (%4.1f%%), %.1f cards played a game\n" (i + 1) (show b) w (100 * w / fromIntegral games) c
