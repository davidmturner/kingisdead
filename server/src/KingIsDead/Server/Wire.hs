{-# OPTIONS_GHC -Wno-orphans #-}

-- | The JSON the server sends and accepts. Seats are numbered from 0, as in
-- the engine. Factions, regions and cards are their engine names, such as
-- "Scots", "Moray" and "Assemble".
module KingIsDead.Server.Wire
  ( PlayerKind (..)
  , NewGame (..)
  , StepsRequest (..)
  , Option (..)
  , ChoicesResponse (..)
  , ApiError (..)
  ) where

import Data.Aeson
import Data.Aeson.Types (Parser, toJSONKeyText)
import Data.Map.Strict qualified as Map
import Data.Text (Text)
import Data.Text qualified as Text
import KingIsDead
import Text.Read (readMaybe)

-- | Who plays a seat.
data PlayerKind = Human | Computer Bot
  deriving (Eq, Show)

instance ToJSON PlayerKind where
  toJSON Human = "human"
  toJSON (Computer RandomBot) = "random"
  toJSON (Computer GreedyBot) = "greedy"
  toJSON (Computer MctsBot) = "mcts"

instance FromJSON PlayerKind where
  parseJSON = withText "player" $ \t -> case t of
    "human" -> pure Human
    "random" -> pure (Computer RandomBot)
    "greedy" -> pure (Computer GreedyBot)
    "mcts" -> pure (Computer MctsBot)
    _ -> fail "a player is \"human\", \"random\", \"greedy\" or \"mcts\""

-- | A request for a new game. Seats are in turn order; the first starts.
data NewGame = NewGame
  { ngPlayers :: [PlayerKind]
  , ngMode :: Mode
  , ngSeed :: Maybe Int
  }
  deriving (Eq, Show)

instance FromJSON NewGame where
  parseJSON = withObject "new game" $ \o -> do
    mode' <- o .:? "mode" .!= Basic
    NewGame <$> o .: "players" <*> pure mode' <*> o .:? "seed"

instance ToJSON Mode where
  toJSON Basic = "basic"
  toJSON Advanced = "advanced"

instance FromJSON Mode where
  parseJSON = withText "mode" $ \t -> case t of
    "basic" -> pure Basic
    "advanced" -> pure Advanced
    _ -> fail "a mode is \"basic\" or \"advanced\""

-- | Choices made so far by a seat, towards one move.
data StepsRequest = StepsRequest
  { srSeat :: Seat
  , srSteps :: [Step]
  }

instance FromJSON StepsRequest where
  parseJSON = withObject "steps" $ \o ->
    StepsRequest <$> (Seat <$> o .: "seat") <*> o .:? "steps" .!= []

-- | One option for the next choice, with a description for people.
data Option = Option Step Text

instance ToJSON Option where
  toJSON (Option s label) = object ["step" .= s, "label" .= label]

data ChoicesResponse = ChoicesResponse
  { crOptions :: [Option]
  , crComplete :: Maybe Text
  -- ^ When the steps already make a move: that move, described.
  }

instance ToJSON ChoicesResponse where
  toJSON (ChoicesResponse os c) = object ["options" .= os, "complete" .= c]

data ApiError
  = NoSuchGame
  | NotYourTurn
  | NotAHumanSeat
  | GameHasEnded
  | IllegalSteps
  | BadGame Text
  | BadRequest Text
  deriving (Eq, Show)

instance ToJSON ApiError where
  toJSON e = object ["error" .= code, "message" .= message]
    where
      (code, message) = case e of
        NoSuchGame -> ("no-such-game", "There is no game with that id.")
        NotYourTurn -> ("not-your-turn", "It is not that seat's turn.")
        NotAHumanSeat -> ("not-a-human-seat", "A computer player plays that seat.")
        GameHasEnded -> ("game-over", "The game has ended.")
        IllegalSteps -> ("illegal-steps", "Those choices do not lead to a legal move.")
        BadGame m -> ("bad-game", m)
        BadRequest m -> ("bad-request", m) :: (Text, Text)

-- Engine types --------------------------------------------------------------

enumJSON :: Show a => a -> Value
enumJSON = String . Text.pack . show

enumParser :: Read a => String -> Value -> Parser a
enumParser what = withText what $ \t -> maybe (fail ("unknown " <> what <> " " <> show t)) pure (readMaybe (Text.unpack t))

instance ToJSON Faction where toJSON = enumJSON
instance FromJSON Faction where parseJSON = enumParser "faction"
instance ToJSONKey Faction where toJSONKey = toJSONKeyText (Text.pack . show)
instance ToJSON Region where toJSON = enumJSON
instance FromJSON Region where parseJSON = enumParser "region"
instance ToJSON Card where toJSON = enumJSON
instance FromJSON Card where parseJSON = enumParser "card"
instance ToJSON Seat where toJSON (Seat s) = toJSON s

-- | A pool as counts for all three factions, such as
-- {"Scots": 2, "Welsh": 0, "English": 1}.
instance ToJSON Pool where
  toJSON p = toJSON (Map.fromList [(f, count f p) | f <- allFactions])

instance ToJSON Holder where
  toJSON h = case h of
    Open -> object ["kind" .= ("open" :: Text)]
    Unstable -> object ["kind" .= ("unstable" :: Text)]
    Controlled f -> object ["kind" .= ("controlled" :: Text), "faction" .= f]

instance ToJSON Ending where
  toJSON Invasion = "invasion"
  toJSON Coronation = "coronation"

instance ToJSON Step where
  toJSON s = case s of
    ChoosePass -> tag "pass" []
    ChooseCard c -> tag "card" ["card" .= c]
    ChooseNoEffect -> tag "noEffect" []
    ChoosePlace f r -> tag "place" ["faction" .= f, "region" .= r]
    ChooseSpaces a b -> tag "spaces" ["a" .= a, "b" .= b]
    ChooseDisc r -> tag "disc" ["region" .= r]
    ChooseFrom r fs -> tag "from" ["region" .= r, "factions" .= fs]
    ChooseWith r fs -> tag "with" ["region" .= r, "factions" .= fs]
    ChooseInto r -> tag "into" ["region" .= r]
    ChooseReturn f r -> tag "return" ["faction" .= f, "region" .= r]
    ChooseCopy c -> tag "copy" ["card" .= c]
    ChooseSummon Nothing -> tag "summon" ["region" .= Null, "faction" .= Null]
    ChooseSummon (Just (r, f)) -> tag "summon" ["region" .= r, "faction" .= f]
    where
      tag :: Text -> [(Key, Value)] -> Value
      tag k fields = object (("step" .= k) : fields)

instance FromJSON Step where
  parseJSON = withObject "step" $ \o -> do
    kind <- o .: "step"
    case kind :: Text of
      "pass" -> pure ChoosePass
      "card" -> ChooseCard <$> o .: "card"
      "noEffect" -> pure ChooseNoEffect
      "place" -> ChoosePlace <$> o .: "faction" <*> o .: "region"
      "spaces" -> ChooseSpaces <$> o .: "a" <*> o .: "b"
      "disc" -> ChooseDisc <$> o .:? "region"
      "from" -> ChooseFrom <$> o .: "region" <*> o .: "factions"
      "with" -> ChooseWith <$> o .: "region" <*> o .: "factions"
      "into" -> ChooseInto <$> o .: "region"
      "return" -> ChooseReturn <$> o .: "faction" <*> o .: "region"
      "copy" -> ChooseCopy <$> o .: "card"
      "summon" -> do
        r <- o .:? "region"
        f <- o .:? "faction"
        pure (ChooseSummon ((,) <$> r <*> f))
      _ -> fail ("unknown step " <> show kind)
