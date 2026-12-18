-- | Small helpers for reading command-line options.
module Options
  ( flagValue
  , hasFlag
  , gameMode
  , positional
  ) where

import KingIsDead (Mode (..))

import Text.Read (readMaybe)

-- | The value after a flag such as @--seed@, if present and readable.
flagValue :: Read a => String -> [String] -> Maybe a
flagValue flag args = case dropWhile (/= flag) args of
  (_ : v : _) -> readMaybe v
  _ -> Nothing

-- | Whether a flag that takes no value, such as @--advanced@, is present.
hasFlag :: String -> [String] -> Bool
hasFlag = elem

-- | The advanced game with @--advanced@, otherwise the basic game.
gameMode :: [String] -> Mode
gameMode args = if hasFlag "--advanced" args then Advanced else Basic

-- | Flags that take no value.
switches :: [String]
switches = ["--advanced"]

-- | Arguments that are not flags or flag values.
positional :: [String] -> [String]
positional [] = []
positional (a : rest)
  | a `elem` switches = positional rest
  | take 2 a == "--" = positional (drop 1 rest)
  | otherwise = a : positional rest
