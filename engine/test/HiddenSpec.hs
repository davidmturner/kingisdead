module HiddenSpec (spec) where

import Data.List (sort, (\\))
import Data.Map.Strict qualified as Map
import Fixtures
import KingIsDead
import System.Random (mkStdGen)
import Test.Hspec

-- | The same game with the other players' cunning cards dealt differently:
-- seat 1 and seat 2 hold each other's cunning cards, and seat 2 also holds
-- what was in the box.
shuffled :: GameState -> GameState
shuffled g = g {hands = Map.fromList [(Seat 0, mine), (Seat 1, basic h1 <> take 3 others), (Seat 2, basic h2 <> drop 3 others)]}
  where
    hand s = Map.findWithDefault [] (Seat s) (hands g)
    mine = hand 0
    h1 = hand 1
    h2 = hand 2
    basic = filter (`notElem` cunningCards)
    others = take 6 (reverse (cunningCards \\ mine))

spec :: Spec
spec = do
  describe "unseen cards" $ do
    it "are none in the basic game" $
      unseenCards (Seat 0) (setUp 3 Basic 1) `shouldBe` []

    it "are every cunning card not in the player's hand or played" $ do
      let g = setUp 3 Advanced 1
          g' = g {discards = Map.insert (Seat 2) [Aid] (discards g)}
          mine = Map.findWithDefault [] (Seat 0) (hands g)
      sort (unseenCards (Seat 0) g') `shouldBe` sort (cunningCards \\ (mine <> [Aid]))

  describe "a redeal" $ do
    let g = setUp 3 Advanced 4
        (r, _) = redeal (Seat 0) g (mkStdGen 1)
        hand s st = Map.findWithDefault [] s (hands st)

    it "keeps the player's own hand and everyone's basic cards" $ do
      hand (Seat 0) r `shouldBe` hand (Seat 0) g
      mapM_ (\s -> filter (`notElem` cunningCards) (hand s r) `shouldBe` filter (`notElem` cunningCards) (hand s g)) (seats 3)

    it "keeps every hand's size, and deals only cards the player has not seen" $ do
      mapM_ (\s -> length (hand s r) `shouldBe` length (hand s g)) (seats 3)
      let dealt = concat [filter (`elem` cunningCards) (hand s r) | s <- [Seat 1, Seat 2]]
      dealt `shouldSatisfy` all (`elem` unseenCards (Seat 0) g)

    it "changes nothing else" $
      r {hands = hands g} `shouldBe` g

  describe "computer players" $
    it "choose the same move whoever holds the cards they cannot see" $ do
      let quick = defaultMcts {mctsIterations = 20}
      mapM_
        ( \seed -> do
            let g = withTrack allRegions (setUp 3 Advanced seed)
                g' = shuffled g
            hands g' `shouldNotBe` hands g
            fmap fst (botMove GreedyBot g (mkStdGen seed)) `shouldBe` fmap fst (botMove GreedyBot g' (mkStdGen seed))
            fmap fst (mctsMove quick g (mkStdGen seed)) `shouldBe` fmap fst (mctsMove quick g' (mkStdGen seed))
        )
        [1 .. 6]
