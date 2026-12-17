-- | Small helpers for reading command-line options.
module Options
  ( flagValue
  , positional
  ) where

import Text.Read (readMaybe)

-- | The value after a flag such as @--seed@, if present and readable.
flagValue :: Read a => String -> [String] -> Maybe a
flagValue flag args = case dropWhile (/= flag) args of
  (_ : v : _) -> readMaybe v
  _ -> Nothing

-- | Arguments that are not flags or flag values.
positional :: [String] -> [String]
positional [] = []
positional (a : rest)
  | take 2 a == "--" = positional (drop 1 rest)
  | otherwise = a : positional rest
