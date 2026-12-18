-- | Run the game server.
module Main (main) where

import Data.Maybe (fromMaybe)
import KingIsDead.Server.Api
import KingIsDead.Server.Game (newRegistry)
import Network.Wai.Handler.Warp (run)
import System.Environment (lookupEnv)
import Text.Read (readMaybe)

main :: IO ()
main = do
  port <- fromMaybe 8080 . (>>= readMaybe) <$> lookupEnv "PORT"
  delayMs <- fromMaybe 600 . (>>= readMaybe) <$> lookupEnv "COMPUTER_DELAY_MS"
  registry <- newRegistry
  putStrLn ("The King Is Dead server on http://localhost:" <> show port)
  run port (application (Config (delayMs * 1000)) registry)
