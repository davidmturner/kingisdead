module BoardSpec (spec) where

import KingIsDead
import Test.Hspec

spec :: Spec
spec = do
  it "has the 13 borders read from the map (rules Appendix A)" $
    length borderPairs `shouldBe` 13

  it "is symmetric" $
    and [borders a b == borders b a | a <- allRegions, b <- allRegions]

  it "never makes a region border itself" $
    not (any (\r -> borders r r) allRegions)

  it "matches the table in rules Appendix A" $ do
    bordering Moray `shouldBe` [Strathclyde]
    bordering Strathclyde `shouldBe` [Moray, Lancaster, Northumbria]
    bordering Lancaster `shouldBe` [Strathclyde, Northumbria, Gwynedd, Warwick]
    bordering Northumbria `shouldBe` [Strathclyde, Lancaster, Warwick, Essex]
    bordering Gwynedd `shouldBe` [Lancaster, Warwick, Devon]
    bordering Warwick `shouldBe` [Lancaster, Northumbria, Gwynedd, Essex, Devon]
    bordering Essex `shouldBe` [Northumbria, Warwick, Devon]
    bordering Devon `shouldBe` [Gwynedd, Warwick, Essex]

  it "puts each faction's home region where §3 says" $ do
    homeRegion Scots `shouldBe` Moray
    homeRegion Welsh `shouldBe` Gwynedd
    homeRegion English `shouldBe` Essex
