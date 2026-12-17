module SetupSpec (spec) where

import Data.List (sort)
import Data.Map.Strict qualified as Map
import KingIsDead
import System.Random (mkStdGen)
import Test.Hspec
import Test.QuickCheck hiding (total)

setUp :: Int -> Mode -> Int -> GameState
setUp n m seed =
  either (error . show) id $
    newGame (SetupOptions n m (Seat 0)) (mkStdGen seed)

players :: Gen Int
players = chooseInt (2, 4)

modes :: Gen Mode
modes = elements [Basic, Advanced]

forAllGames :: Testable p => (Int -> GameState -> p) -> Property
forAllGames p =
  forAll players $ \n -> forAll modes $ \m -> property $ \seed -> p n (setUp n m seed)

spec :: Spec
spec = do
  describe "follower counts (§3 steps 2 and 4)" $ do
    it "keeps 54 followers in play, or 48 with two players" $
      forAllGames $ \n g ->
        followerTotal g === if n == 2 then 48 else 54

    it "keeps 18 of each faction, or 16 with two players" $
      forAllGames $ \n g ->
        let inPlay f =
              count f (followersOnBoard g)
                + count f (supply g)
                + sum (map (count f) (Map.elems (courts g)))
         in conjoin [inPlay f === followersPerFaction n | f <- allFactions]

    it "puts four followers in every region" $
      forAllGames $ \_ g ->
        conjoin [total (followers rs) === 4 | rs <- Map.elems (regions g)]

    it "keeps at least two home followers in each home region" $
      forAllGames $ \_ g ->
        conjoin
          [ count f (followers (regions g Map.! homeRegion f)) >= 2
          | f <- allFactions
          ]

    it "gives every player two followers in court" $
      forAllGames $ \n g ->
        Map.keys (courts g) === seats n
          .&&. conjoin [total c === 2 | c <- Map.elems (courts g)]

  describe "discs and track (§3 steps 5 and 6)" $ do
    it "starts every region open" $
      forAllGames $ \_ g ->
        all ((== Open) . holder) (Map.elems (regions g))

    it "gives each player one negotiation disc" $
      forAllGames $ \n g ->
        negotiationDiscs g === Map.fromList [(s, 1) | s <- seats n]

    it "deals the eight region cards face up to spaces 1 to 8" $
      forAllGames $ \_ g ->
        Map.keys (track g) === [1 .. 8]
          .&&. sort (map rcRegion (Map.elems (track g))) === allRegions
          .&&. all (\c -> rcFaceUp c && not (rcNegotiated c)) (Map.elems (track g))

  describe "hands" $ do
    it "deals the basic eight cards in the basic game (§3 step 6.1)" $ do
      let g = setUp 3 Basic 1
      Map.elems (hands g) `shouldBe` replicate 3 basicHand
      sort basicHand
        `shouldBe` sort
          [ ScottishSupport
          , WelshSupport
          , EnglishSupport
          , Negotiate
          , Manoeuvre
          , Outmanoeuvre
          , Assemble
          , Assemble
          ]

    it "swaps the Support cards for three unique cunning cards in the advanced game (§3.1)" $
      forAll players $ \n -> property $ \seed ->
        let g = setUp n Advanced seed
            hs = Map.elems (hands g)
            cunning = concatMap (filter (`elem` cunningCards)) hs
         in conjoin
              [ conjoin [length h === 8 | h <- hs]
              , conjoin [not (any (`elem` supportCards) h) | h <- hs]
              , length cunning === 3 * n
              , length cunning === length (Map.keys (Map.fromList [(c, ()) | c <- cunning]))
              ]

  describe "options" $ do
    it "is deterministic for a given seed" $
      property $ \seed -> setUp 4 Advanced seed === setUp 4 Advanced seed

    it "rejects one or five players" $ do
      let opts n = SetupOptions n Basic (Seat 0)
      newGame (opts 1) (mkStdGen 0) `shouldBe` Left (UnsupportedPlayerCount 1)
      newGame (opts 5) (mkStdGen 0) `shouldBe` Left (UnsupportedPlayerCount 5)

    it "rejects a start seat that is not at the table" $
      newGame (SetupOptions 3 Basic (Seat 3)) (mkStdGen 0)
        `shouldBe` Left (StartSeatOutOfRange (Seat 3))

    it "starts with the chosen start player (§3 step 7)" $
      fmap toAct (newGame (SetupOptions 4 Basic (Seat 2)) (mkStdGen 0))
        `shouldBe` Right (Seat 2)
