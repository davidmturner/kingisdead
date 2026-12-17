module Main (main) where

import KingIsDead (rulesEdition)
import Test.Hspec

main :: IO ()
main = hspec $
  describe "KingIsDead" $
    it "follows the second edition rulebook" $
      rulesEdition `shouldBe` "Second Edition (Osprey Games, 2020)"
