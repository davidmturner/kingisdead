module Main (main) where

import AISpec qualified
import BoardSpec qualified
import ChoicesSpec qualified
import CunningSpec qualified
import DescribeSpec qualified
import ExplainSpec qualified
import HiddenSpec qualified
import PlacementSpec qualified
import ScoreSpec qualified
import SetupSpec qualified
import StruggleSpec qualified
import SwapSpec qualified
import TurnSpec qualified
import Test.Hspec

main :: IO ()
main = hspec $ do
  describe "Board" BoardSpec.spec
  describe "Setup" SetupSpec.spec
  describe "Power struggles" StruggleSpec.spec
  describe "Scoring" ScoreSpec.spec
  describe "Turns" TurnSpec.spec
  describe "Placement cards" PlacementSpec.spec
  describe "Swap cards" SwapSpec.spec
  describe "Building moves step by step" ChoicesSpec.spec
  describe "Cunning action cards" CunningSpec.spec
  describe "Hidden cards" HiddenSpec.spec
  describe "Describing moves" DescribeSpec.spec
  describe "Explaining the result" ExplainSpec.spec
  describe "Computer players" AISpec.spec
