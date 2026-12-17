module Main (main) where

import BoardSpec qualified
import ScoreSpec qualified
import SetupSpec qualified
import StruggleSpec qualified
import Test.Hspec

main :: IO ()
main = hspec $ do
  describe "Board" BoardSpec.spec
  describe "Setup" SetupSpec.spec
  describe "Power struggles" StruggleSpec.spec
  describe "Scoring" ScoreSpec.spec
