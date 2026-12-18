{-# LANGUAGE DataKinds #-}
{-# LANGUAGE TypeOperators #-}

-- | The HTTP API, under /api. See docs/api.md.
module KingIsDead.Server.Api
  ( Api
  , Config (..)
  , application
  ) where

import Control.Concurrent (forkIO)
import Control.Concurrent.STM
import Control.Monad (void)
import Control.Monad.IO.Class (liftIO)
import Data.Aeson (Value, encode)
import Data.Text (Text)
import Data.Text qualified as Text
import KingIsDead (Seat (..))
import KingIsDead.Server.Game
import KingIsDead.Server.Live (liveApp)
import KingIsDead.Server.View
import KingIsDead.Server.Wire
import Network.HTTP.Types (hContentType, status404)
import Network.Wai (responseLBS)
import Network.Wai.Application.Static (defaultFileServerSettings)
import Network.Wai.Handler.WebSockets (websocketsOr)
import Network.WebSockets (defaultConnectionOptions)
import Servant

type Api =
  "api"
    :> "games"
    :> ( ReqBody '[JSON] NewGame :> PostCreated '[JSON] Value
           :<|> Capture "game" Text :> QueryParam "seat" Int :> Get '[JSON] Value
           :<|> Capture "game" Text :> "choices" :> ReqBody '[JSON] StepsRequest :> Post '[JSON] ChoicesResponse
           :<|> Capture "game" Text :> "moves" :> ReqBody '[JSON] StepsRequest :> Post '[JSON] Value
       )
    :<|> Raw

data Config = Config
  { computerDelay :: Int
  -- ^ Microseconds a computer player waits before moving.
  , webDir :: Maybe FilePath
  -- ^ The built web interface, served at /, if there is one.
  }

-- | The whole server: the HTTP API, and live updates over WebSockets.
application :: Config -> Registry -> Application
application config registry =
  websocketsOr defaultConnectionOptions (liveApp registry) $
    serveWithContext (Proxy :: Proxy Api) (formatters :. EmptyContext) (server config registry)

-- | Report malformed requests in the same JSON shape as other errors.
formatters :: ErrorFormatters
formatters =
  defaultErrorFormatters
    { bodyParserErrorFormatter = \_ _ message -> jsonError err400 (BadRequest (Text.pack message))
    , urlParseErrorFormatter = \_ _ message -> jsonError err400 (BadRequest (Text.pack message))
    }

server :: Config -> Registry -> Server Api
server config registry = (create :<|> view :<|> choices :<|> move) :<|> web
  where
    web = case webDir config of
      -- File-server settings serve index.html at / and revalidate files
      -- with ETags, so a rebuilt interface is picked up.
      Just dir -> serveDirectoryWith (defaultFileServerSettings dir)
      Nothing -> Tagged $ \_ send ->
        send (responseLBS status404 [(hContentType, "application/json")] (encode (BadRequest "There is nothing at that address.")))

    create ng = do
      result <- liftIO (createGame registry ng)
      tv <- either (failWith err400) pure result
      void (liftIO (forkIO (runComputers (computerDelay config) tv)))
      viewFor Nothing <$> liftIO (readTVarIO tv)

    view key seat = do
      tv <- lookupOr404 key
      viewFor (Seat <$> seat) <$> liftIO (readTVarIO tv)

    choices key req = do
      tv <- lookupOr404 key
      game <- liftIO (readTVarIO tv)
      either (failWith err409) pure (choicesFor game (srSeat req) (srSteps req))

    move key req = do
      tv <- lookupOr404 key
      result <- liftIO (atomically (submitSteps tv (srSeat req) (srSteps req)))
      either (failWith err409) (pure . viewFor (Just (srSeat req))) result

    lookupOr404 key = liftIO (findGame registry key) >>= maybe (failWith err404 NoSuchGame) pure

-- | Fail with a JSON error body. Illegal choices are a bad request; the
-- other refusals are about the game's state, so they are conflicts.
failWith :: ServerError -> ApiError -> Handler a
failWith status e = throwError (jsonError (statusFor e) e)
  where
    statusFor IllegalSteps = err400
    statusFor (BadGame _) = err400
    statusFor (BadRequest _) = err400
    statusFor NoSuchGame = err404
    statusFor _ = status

jsonError :: ServerError -> ApiError -> ServerError
jsonError status e =
  status
    { errBody = encode e
    , errHeaders = [(hContentType, "application/json")]
    }
