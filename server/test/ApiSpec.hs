module ApiSpec (spec) where

import Data.Aeson
import Data.Aeson.KeyMap qualified as KeyMap
import Data.ByteString (ByteString)
import Data.ByteString.Lazy qualified as Lazy
import Data.Text.Encoding (encodeUtf8)
import KingIsDead.Server.Api
import KingIsDead.Server.Game (newRegistry)
import Network.HTTP.Types (methodPost, statusCode)
import Network.Wai (Application)
import Network.Wai.Test (SResponse (..))
import Test.Hspec
import Test.Hspec.Wai
import Test.Hspec.Wai.Internal (runWaiSession)
import System.FilePath ((</>))
import System.IO.Temp (withSystemTempDirectory)

app :: IO Application
app = application (Config 0 Nothing) <$> newRegistry

-- | The server with a built web interface to serve.
appWithWeb :: FilePath -> IO Application
appWithWeb dir = application (Config 0 (Just dir)) <$> newRegistry

postJSON :: ByteString -> Lazy.ByteString -> WaiSession st SResponse
postJSON path = request methodPost path [("Content-Type", "application/json")]

-- | The value at a key of the JSON object in a response body.
field :: Key -> SResponse -> Maybe Value
field k r = case decode (simpleBody r) of
  Just (Object o) -> KeyMap.lookup k o
  _ -> Nothing

twoHumans :: Lazy.ByteString
twoHumans = "{\"players\":[\"human\",\"human\"],\"seed\":3}"

-- | Make a game and return its path.
newGamePath :: WaiSession st ByteString
newGamePath = do
  r <- postJSON "/api/games" twoHumans
  case field "id" r of
    Just (String key) -> pure ("/api/games/" <> encodeUtf8 key)
    _ -> error ("no game id in " <> show (simpleBody r))

jsonError :: Integer -> ResponseMatcher
jsonError status = (fromInteger status) {matchHeaders = ["Content-Type" <:> "application/json"]}

spec :: Spec
spec = do
  describe "with a web interface" webSpec
  apiSpec

apiSpec :: Spec
apiSpec = with app $ do
  it "creates a game and shows its board" $ do
    r <- postJSON "/api/games" twoHumans
    liftIO $ statusCode (simpleStatus r) `shouldBe` 201
    liftIO $ field "version" r `shouldBe` Just (Number 0)

  it "counts followers by faction" $ do
    r <- postJSON "/api/games" twoHumans
    let keys = case field "supply" r of
          Just (Object o) -> Just (KeyMap.keys o)
          _ -> Nothing
    liftIO $ keys `shouldBe` Just ["English", "Scots", "Welsh"]

  it "shows a game to a seat" $ do
    path <- newGamePath
    r <- get (path <> "?seat=0")
    liftIO $ field "viewer" r `shouldBe` Just (Number 0)

  it "lists the options for the next choice" $ do
    path <- newGamePath
    r <- postJSON (path <> "/choices") "{\"seat\":0,\"steps\":[{\"step\":\"card\",\"card\":\"ScottishSupport\"}]}"
    liftIO $ field "complete" r `shouldBe` Just Null
    liftIO $ fmap size (field "options" r) `shouldBe` Just 1

  it "takes a move made of steps, and refuses others" $ do
    path <- newGamePath
    postJSON (path <> "/moves") "{\"seat\":0,\"steps\":[{\"step\":\"card\",\"card\":\"Assemble\"}]}" `shouldRespondWith` jsonError 400
    postJSON (path <> "/moves") "{\"seat\":1,\"steps\":[{\"step\":\"pass\"}]}" `shouldRespondWith` jsonError 409
    r <- postJSON (path <> "/moves") "{\"seat\":0,\"steps\":[{\"step\":\"pass\"}]}"
    liftIO $ field "version" r `shouldBe` Just (Number 1)

  it "shows a seat its own hand, and no other, in the advanced game" $ do
    r <- postJSON "/api/games" "{\"players\":[\"human\",\"human\"],\"mode\":\"advanced\",\"seed\":3}"
    liftIO $ field "mode" r `shouldBe` Just (String "advanced")
    path <- case field "id" r of
      Just (String key) -> pure ("/api/games/" <> encodeUtf8 key)
      _ -> error "no game id"
    seen <- get (path <> "?seat=0")
    liftIO $ fmap (map handShown) (players seen) `shouldBe` Just [True, False]
    spectator <- get path
    liftIO $ fmap (map handShown) (players spectator) `shouldBe` Just [False, False]

  it "answers errors in JSON" $ do
    get "/api/games/nope" `shouldRespondWith` jsonError 404
    get "/nowhere" `shouldRespondWith` jsonError 404
    postJSON "/api/games" "{\"players\":[\"human\"]}" `shouldRespondWith` jsonError 400
    postJSON "/api/games" "{\"players\":[\"human\",\"human\"],\"mode\":\"expert\"}" `shouldRespondWith` jsonError 400
    postJSON "/api/games" "not json" `shouldRespondWith` jsonError 400
  where
    size (Array a) = length a
    size _ = 0
    players resp = case field "players" resp of
      Just (Array ps) -> Just (foldr (:) [] ps)
      _ -> Nothing
    handShown (Object p) = case KeyMap.lookup "hand" p of
      Just (Array _) -> True
      _ -> False
    handShown _ = False

webSpec :: Spec
webSpec = around withWebDir $ do
  it "serves the web interface at /, alongside the API" $ \dir -> do
    app' <- appWithWeb dir
    flip runWaiSession app' $ do
      get "/" `shouldRespondWith` "<p>board</p>" {matchStatus = 200}
      get "/api/games/nope" `shouldRespondWith` jsonError 404
  where
    withWebDir action = withSystemTempDirectory "web" $ \dir -> do
      writeFile (dir </> "index.html") "<p>board</p>"
      action dir
