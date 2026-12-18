module Main (main) where

import ApiSpec qualified
import GameSpec qualified
import LiveSpec qualified
import Test.Hspec

main :: IO ()
main = hspec $ do
  describe "Game store" GameSpec.spec
  describe "HTTP API" ApiSpec.spec
  describe "Live updates" LiveSpec.spec
