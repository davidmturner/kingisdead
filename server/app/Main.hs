-- | Run the game server.
module Main (main) where

import Data.Maybe (fromMaybe)
import KingIsDead.Server.Api
import KingIsDead.Server.Game (newRegistry)
import Network.Wai.Handler.Warp (run)
import System.Directory (doesFileExist)
import System.Environment (lookupEnv)
import System.FilePath ((</>))
import Text.Read (readMaybe)

main :: IO ()
main = do
  port <- fromMaybe 8080 . (>>= readMaybe) <$> lookupEnv "PORT"
  delayMs <- fromMaybe 600 . (>>= readMaybe) <$> lookupEnv "COMPUTER_DELAY_MS"
  -- Serve the built web interface too, when it has been built.
  web <- lookupEnv "WEB_DIR" >>= \dir -> do
    let candidate = fromMaybe "web/dist" dir
    found <- doesFileExist (candidate </> "index.html")
    pure (if found then Just candidate else Nothing)
  registry <- newRegistry
  putStrLn ("The King Is Dead server on http://localhost:" <> show port)
  putStrLn $ case web of
    Just dir -> "Serving the web interface from " <> dir <> "."
    Nothing -> "No built web interface found: run npm run build in web/, or set WEB_DIR."
  run port (application (Config (delayMs * 1000) web) registry)
