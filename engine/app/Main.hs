-- | Terminal client: play The King Is Dead, or run computer-player
-- tournaments.
module Main (main) where

import Tournament (runTournament)
import Play (runPlay)
import System.Environment (getArgs)
import System.Exit (exitFailure)
import System.IO (hPutStrLn, stderr)

usage :: String
usage =
  unlines
    [ "Usage:"
    , "  kingisdead play SEAT SEAT [SEAT [SEAT]] [--advanced] [--seed N]"
    , "  kingisdead tournament BOT BOT [BOT [BOT]] [--advanced] [--games N] [--seed N]"
    , ""
    , "SEAT is human, random, greedy or mcts. BOT is random, greedy or mcts."
    , "Seats are listed in turn order; the first seat starts."
    , "--advanced plays the advanced game, with the cunning action cards."
    ]

main :: IO ()
main = do
  args <- getArgs
  case args of
    ("play" : rest) -> runPlay rest
    ("tournament" : rest) -> runTournament rest
    _ -> hPutStrLn stderr usage >> exitFailure
