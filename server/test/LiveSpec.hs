module LiveSpec (spec) where

import Control.Concurrent.STM
import Data.Aeson
import Data.Aeson.KeyMap qualified as KeyMap
import Data.Text qualified as Text
import KingIsDead
import KingIsDead.Server.Api
import KingIsDead.Server.Game
import KingIsDead.Server.Wire
import Network.Wai.Handler.Warp (testWithApplication)
import Network.WebSockets qualified as WS
import System.Timeout (timeout)
import Test.Hspec

versionOf :: Value -> Maybe Value
versionOf (Object o) = KeyMap.lookup "version" o
versionOf _ = Nothing

receiveView :: WS.Connection -> IO (Maybe Value)
receiveView conn = do
  r <- timeout 5000000 (WS.receiveData conn)
  pure (r >>= decode)

spec :: Spec
spec = do
  it "sends the view at once, then again after each move" $ do
    registry <- newRegistry
    Right tv <- createGame registry (NewGame [Human, Human] Basic (Just 3))
    key <- gameId <$> readTVarIO tv
    testWithApplication (pure (application (Config 0 Nothing) registry)) $ \port ->
      WS.runClient "127.0.0.1" port ("/api/games/" <> Text.unpack key <> "/live?seat=0") $ \conn -> do
        first <- receiveView conn
        (first >>= versionOf) `shouldBe` Just (Number 0)
        _ <- atomically (submitSteps tv (Seat 0) [ChoosePass])
        second <- receiveView conn
        (second >>= versionOf) `shouldBe` Just (Number 1)
        WS.sendClose conn ("done" :: Text.Text)

  it "refuses live updates for a game that does not exist" $ do
    registry <- newRegistry
    testWithApplication (pure (application (Config 0 Nothing) registry)) $ \port ->
      WS.runClient "127.0.0.1" port "/api/games/nope/live" (\_ -> pure ())
        `shouldThrow` anyException
