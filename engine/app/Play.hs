-- | Playing in the terminal. Each seat is a human or a computer player.
module Play (runPlay) where

import Data.Char (isDigit, toLower)
import Data.List (intercalate)
import Data.Map.Strict qualified as Map
import KingIsDead
import Options
import System.Exit (exitFailure, exitSuccess)
import System.IO (hFlush, hPutStrLn, isEOF, stderr, stdout)
import System.Random (StdGen, mkStdGen, randomIO)
import Text.Read (readMaybe)

data Seat' = HumanSeat | BotSeat Bot

seatName :: Seat' -> String
seatName HumanSeat = "human"
seatName (BotSeat RandomBot) = "random"
seatName (BotSeat GreedyBot) = "greedy"

parseSeat :: String -> Maybe Seat'
parseSeat s = case map toLower s of
  "human" -> Just HumanSeat
  "random" -> Just (BotSeat RandomBot)
  "greedy" -> Just (BotSeat GreedyBot)
  _ -> Nothing

runPlay :: [String] -> IO ()
runPlay args = do
  players <- case traverse parseSeat (positional args) of
    Just ps | length ps >= 2 && length ps <= 4 -> pure ps
    _ -> hPutStrLn stderr "Give 2 to 4 seats: human, random or greedy." >> exitFailure
  seed <- maybe randomIO pure (flagValue "--seed" args)
  putStrLn ("Game seed " <> show (seed :: Int) <> ". Seats in turn order:")
  mapM_ (\(i, p) -> putStrLn ("  Seat " <> show i <> ": " <> seatName p)) (zip [1 :: Int ..] players)
  g0 <- either (\e -> hPutStrLn stderr (show e) >> exitFailure) pure $
    newGame (SetupOptions (length players) Basic (Seat 0)) (mkStdGen seed)
  -- A human sees the board before each of their turns anyway.
  case players of
    (BotSeat _ : _) -> putStrLn "" >> putStr (describeBoard g0)
    _ -> pure ()
  loop players (mkStdGen (seed + 1)) g0

loop :: [Seat'] -> StdGen -> GameState -> IO ()
loop players gen g = case ended g of
  Just _ -> finish g
  Nothing -> do
    let Seat s = toAct g
    (move, gen') <- case players !! s of
      HumanSeat -> do
        m <- askMove g
        pure (m, gen)
      BotSeat b -> case botMove b g gen of
        Just r -> pure r
        Nothing -> exitFailure
    let g' = applyLegal move g
    putStrLn ("Seat " <> show (s + 1) <> " " <> describeMove move <> ".")
    -- Show the outcome of any power struggle the move triggered.
    case (contestedRegion g, contestedRegion g') of
      (Just r, after) | after /= Just r -> do
        let holder' = maybe Open holder (Map.lookup r (regions g'))
        putStrLn ("Power struggle in " <> show r <> ": " <> describeHolder holder' <> ".")
        putStrLn ""
        putStr (describeBoard g')
      _ -> pure ()
    loop players gen' g'

describeHolder :: Holder -> String
describeHolder Open = "still open"
describeHolder Unstable = "unstable"
describeHolder (Controlled f) = factionName f <> " control"

-- | Ask a human for a move, one choice at a time.
askMove :: GameState -> IO Move
askMove g = do
  putStrLn ""
  putStr (describeBoard g)
  putStrLn ("Your hand: " <> intercalate ", " (map cardName (Map.findWithDefault [] (toAct g) (hands g))))
  go []
  where
    go path = case completeMove g path of
      Just m -> pure m
      Nothing -> case nextChoices g path of
        [only] -> do
          putStrLn ("  Only option: " <> describeStep only)
          go (path <> [only])
        options -> do
          mapM_ (\(i, o) -> putStrLn ("  " <> show i <> ". " <> describeStep o)) (zip [1 :: Int ..] options)
          putStr (if null path then "Choose: " else "Choose (b to go back): ")
          hFlush stdout
          eof <- isEOF
          if eof then putStrLn "" >> putStrLn "No more input: leaving the game." >> exitSuccess else pure ()
          answer <- getLine
          case answer of
            "b" | not (null path) -> go (init path)
            _
              | all isDigit answer
              , Just i <- readMaybe answer
              , i >= 1
              , i <= length options ->
                  go (path <> [options !! (i - 1)])
              | otherwise -> putStrLn "Please type one of the numbers." >> go path

finish :: GameState -> IO ()
finish g = do
  putStrLn ""
  putStr (describeBoard g)
  case score g of
    Nothing -> pure ()
    Just result -> do
      putStrLn ("The game ends with " <> (if resultEnding result == Invasion then "a French invasion." else "a coronation."))
      case resultRanking result of
        [] -> pure ()
        tiers ->
          putStrLn
            ( "Faction power, strongest first: "
                <> intercalate "; " [intercalate " and " (map factionName t) | t <- tiers]
            )
      putStrLn ("Winner: " <> unwords ["Seat " <> show (s + 1) | Seat s <- resultWinners result])
