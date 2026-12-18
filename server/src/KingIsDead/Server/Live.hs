-- | Live updates: a WebSocket at /api/games/:id/live?seat=n sends the seat's
-- view of the game at once, then again after every move.
module KingIsDead.Server.Live
  ( liveApp
  ) where

import Control.Concurrent.STM
import Control.Monad (forever)
import Data.Aeson (encode)
import Data.ByteString.Char8 qualified as BS
import Data.IORef
import Data.Text qualified as Text
import Data.Text.Encoding (decodeUtf8Lenient)
import KingIsDead (Seat (..))
import KingIsDead.Server.Game
import KingIsDead.Server.View
import Network.HTTP.Types (parseQuery)
import Network.WebSockets
import Text.Read (readMaybe)

liveApp :: Registry -> ServerApp
liveApp registry pending = do
  let (path, query) = BS.break (== '?') (requestPath (pendingRequest pending))
      seat = do
        Just v <- lookup "seat" (parseQuery query)
        Seat <$> readMaybe (BS.unpack v)
  case filter (not . BS.null) (BS.split '/' path) of
    ["api", "games", key, "live"] -> do
      found <- findGame registry (decodeUtf8Lenient key)
      case found of
        Nothing -> rejectRequest pending "There is no game with that id."
        Just tv -> do
          conn <- acceptRequest pending
          game0 <- readTVarIO tv
          sendTextData conn (encode (viewFor seat game0))
          seen <- newIORef (gameVersion game0)
          -- Runs until the client goes away, when sending throws.
          withPingThread conn 30 (pure ()) . forever $ do
            v <- readIORef seen
            game <- atomically (awaitVersion tv v)
            writeIORef seen (gameVersion game)
            sendTextData conn (encode (viewFor seat game))
    _ -> rejectRequest pending (BS.pack ("No live updates at " <> Text.unpack (decodeUtf8Lenient path)))
