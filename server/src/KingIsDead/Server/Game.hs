-- | Games in memory. Each game is its seed, its players and the moves made
-- so far; the state is kept alongside so it need not be replayed. Computer
-- players move on a background thread per game.
module KingIsDead.Server.Game
  ( Game (..)
  , LogEntry (..)
  , Registry
  , newRegistry
  , createGame
  , findGame
  , choicesFor
  , submitSteps
  , runComputers
  , awaitVersion
  ) where

import Control.Concurrent (threadDelay)
import Control.Concurrent.STM
import Control.Monad (forM_, when)
import Data.Map.Strict (Map)
import Data.Map.Strict qualified as Map
import Data.Text (Text)
import Data.Text qualified as Text
import Data.Word (Word64)
import KingIsDead
import KingIsDead.Server.Wire
import Numeric (showHex)
import System.Random (mkStdGen, randomIO)

data LogEntry = LogEntry
  { logSeat :: Maybe Seat
  , logText :: Text
  }

data Game = Game
  { gameId :: Text
  , gameSeed :: Int
  , gamePlayers :: [PlayerKind]
  , gameMoves :: [Move]
  -- ^ Newest first.
  , gameState :: GameState
  , gameLog :: [LogEntry]
  -- ^ Newest first.
  , gameVersion :: Int
  -- ^ The number of moves made; clients use it to spot changes.
  }

newtype Registry = Registry (TVar (Map Text (TVar Game)))

newRegistry :: IO Registry
newRegistry = Registry <$> newTVarIO Map.empty

-- | Set up a game and store it. Computer players are not started here: see
-- 'runComputers'.
createGame :: Registry -> NewGame -> IO (Either ApiError (TVar Game))
createGame (Registry games) ng = do
  seed <- maybe randomIO pure (ngSeed ng)
  key <- (\w -> Text.pack (showHex (w :: Word64) "")) <$> randomIO
  case newGame (SetupOptions (length (ngPlayers ng)) (ngMode ng) (Seat 0)) (mkStdGen seed) of
    Left (UnsupportedPlayerCount n) -> pure (Left (BadGame ("A game needs 2 to 4 players, not " <> Text.pack (show n) <> ".")))
    Left e -> pure (Left (BadGame (Text.pack (show e))))
    Right g -> do
      let game = Game key seed (ngPlayers ng) [] g [LogEntry Nothing "The game begins."] 0
      tv <- newTVarIO game
      atomically (modifyTVar' games (Map.insert key tv))
      pure (Right tv)

findGame :: Registry -> Text -> IO (Maybe (TVar Game))
findGame (Registry games) key = Map.lookup key <$> readTVarIO games

-- | Check that a seat may choose now.
mayChoose :: Game -> Seat -> Either ApiError ()
mayChoose game seat@(Seat s)
  | Just _ <- ended (gameState game) = Left GameHasEnded
  | s < 0 || s >= length (gamePlayers game) = Left NotYourTurn
  | toAct (gameState game) /= seat = Left NotYourTurn
  | gamePlayers game !! s /= Human = Left NotAHumanSeat
  | otherwise = Right ()

-- | The options for a seat's next choice.
choicesFor :: Game -> Seat -> [Step] -> Either ApiError ChoicesResponse
choicesFor game seat steps = do
  mayChoose game seat
  let g = gameState game
      options = nextChoices g steps
      complete = completeMove g steps
  when (null options && complete == Nothing) (Left IllegalSteps)
  pure
    ChoicesResponse
      { crOptions = [Option o (Text.pack (describeStep o)) | o <- options]
      , crComplete = Text.pack . describeMove <$> complete
      }

-- | Make a human's move from their choices.
submitSteps :: TVar Game -> Seat -> [Step] -> STM (Either ApiError Game)
submitSteps tv seat steps = do
  game <- readTVar tv
  case mayChoose game seat >> maybe (Left IllegalSteps) Right (completeMove (gameState game) steps) of
    Left e -> pure (Left e)
    Right m -> do
      let game' = record m game
      writeTVar tv game'
      pure (Right game')

-- | Apply a legal move and log it.
record :: Move -> Game -> Game
record m game =
  game
    { gameMoves = m : gameMoves game
    , gameState = g'
    , gameLog = reverse entries <> gameLog game
    , gameVersion = gameVersion game + 1
    }
  where
    g = gameState game
    g' = applyLegal m g
    Seat s = toAct g
    entries =
      LogEntry (Just (toAct g)) (Text.pack ("Seat " <> show (s + 1) <> " " <> describeMove m <> "."))
        : [LogEntry Nothing (Text.pack l) | l <- describeConsequences g g']
        <> [LogEntry Nothing (winnerLine r) | Nothing <- [ended g], Just r <- [score g']]
    winnerLine r = case resultWinners r of
      [Seat w] -> "Seat " <> showT (w + 1) <> " wins."
      ws -> "Seats " <> Text.intercalate " and " [showT (w + 1) | Seat w <- ws] <> " share the win."
    showT = Text.pack . show

-- | Play computer seats whenever it is their turn, until the game ends. Waits
-- the given number of microseconds before each computer move, so people can
-- follow the game. Run it on its own thread.
runComputers :: Int -> TVar Game -> IO ()
runComputers delay tv = do
  next <- atomically $ do
    game <- readTVar tv
    let g = gameState game
        Seat s = toAct g
    case (ended g, gamePlayers game !! s) of
      (Just _, _) -> pure Nothing
      (Nothing, Computer bot) -> pure (Just (bot, game))
      (Nothing, Human) -> retry
  forM_ next $ \(bot, game) -> do
    when (delay > 0) (threadDelay delay)
    -- The seed and the move number fix each computer move, so a game can
    -- be replayed from its seed and players.
    let gen = mkStdGen (gameSeed game * 7919 + gameVersion game)
    forM_ (fst <$> botMove bot (gameState game) gen) $ \m ->
      atomically $ do
        current <- readTVar tv
        -- Only one thread plays computers, so the game cannot have moved on;
        -- check anyway rather than apply a stale move.
        when (gameVersion current == gameVersion game) (writeTVar tv (record m current))
    runComputers delay tv

-- | Wait until the game has passed the given version, then return it.
awaitVersion :: TVar Game -> Int -> STM Game
awaitVersion tv v = do
  game <- readTVar tv
  if gameVersion game > v then pure game else retry
