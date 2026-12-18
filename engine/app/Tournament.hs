-- | Computer-player tournaments: many games, rotating who starts.
module Tournament (runTournament) where

import Control.Monad (forM_, when)
import Data.Char (toLower)
import Data.Map.Strict qualified as Map
import Data.Time.Clock (diffUTCTime, getCurrentTime)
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

data Tally = Tally
  { wins :: !(Map.Map Int Double)
  , cardsPlayed :: !(Map.Map Int Int)
  , invasions :: !Int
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
  -- Each game, the line-up rotates one seat, so every bot starts equally
  -- often. Points: 1 for a win, split evenly on a shared win.
  tally <-
    foldlM' (Tally Map.empty Map.empty 0) [0 .. games - 1] $ \acc i -> do
      let shift = i `mod` n
          lineup = take n (drop shift (cycle (zip [0 :: Int ..] bots)))
          entrant (Seat s) = fst (lineup !! s)
      g0 <- either (\e -> hPutStrLn stderr (show e) >> exitFailure) pure $
        newGame (SetupOptions n Basic (Seat 0)) (mkStdGen (seed0 + i))
      let final = last (playBots (map snd lineup) (mkStdGen (seed0 + i)) g0)
          winners = maybe [] resultWinners (score final)
          share = 1 / fromIntegral (max 1 (length winners)) :: Double
          played s = 8 - length (Map.findWithDefault [] s (hands final))
          acc' =
            acc
              { wins = foldl' (\m s -> Map.insertWith (+) (entrant s) share m) (wins acc) winners
              , cardsPlayed = foldl' (\m s -> Map.insertWith (+) (entrant s) (played s) m) (cardsPlayed acc) (seats n)
              , invasions = invasions acc + (if ended final == Just Invasion then 1 else 0)
              }
      when ((i + 1) `mod` 10 == 0) $ putStr "." >> hFlush stdout
      pure acc'
  end <- getCurrentTime
  putStrLn ""
  let secs = realToFrac (diffUTCTime end start) :: Double
      per m i = fromIntegral (Map.findWithDefault 0 i m) / fromIntegral games :: Double
  printf "%d games, %d players, %.1fs (%.2fs a game), %d ended in invasion\n" games n secs (secs / fromIntegral games) (invasions tally)
  forM_ (zip [0 :: Int ..] bots) $ \(i, b) -> do
    let w = Map.findWithDefault 0 i (wins tally)
    printf "  entrant %d %-10s %6.1f wins (%4.1f%%), %.1f cards played a game\n" (i + 1) (show b) w (100 * w / fromIntegral games) (per (cardsPlayed tally) i)

foldlM' :: Monad m => b -> [a] -> (b -> a -> m b) -> m b
foldlM' z xs f = go z xs
  where
    go acc [] = pure acc
    go acc (y : ys) = do
      acc' <- f acc y
      acc' `seq` go acc' ys
