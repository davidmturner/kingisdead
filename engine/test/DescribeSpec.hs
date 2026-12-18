module DescribeSpec (spec) where

import Fixtures
import KingIsDead
import Test.Hspec

spec :: Spec
spec = do
  it "does not mistake a Negotiate on the contested space for a power struggle" $ do
    let g = setUp 2 Basic 3
        negotiation = head' [m | m@(Play Negotiate (SwapRegionCards 1 _ _) _) <- legalMoves g]
        g' = applyLegal negotiation g
    contestedRegion g' `shouldNotBe` contestedRegion g
    struggles g g' `shouldBe` []
    describeConsequences g g' `shouldBe` []

  it "reports a power struggle and its outcome" $ do
    let g = setUp 2 Basic 3
        g' = applyLegal Pass (applyLegal Pass g)
    map (Just . fst) (struggles g g') `shouldBe` [contestedRegion g]
    describeConsequences g g' `shouldSatisfy` (not . null)
  where
    head' (x : _) = x
    head' [] = error "no Negotiate on space 1"
