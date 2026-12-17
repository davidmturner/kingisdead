module Main (main) where

import BoardSpec qualified
import SetupSpec qualified
import Test.Hspec

main :: IO ()
main = hspec $ do
  describe "Board" BoardSpec.spec
  describe "Setup" SetupSpec.spec
