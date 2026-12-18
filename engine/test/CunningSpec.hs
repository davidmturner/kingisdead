module CunningSpec (spec) where

import Data.List (nub, sort)
import Data.Map.Strict qualified as Map
import Fixtures
import KingIsDead
import System.Random (mkStdGen)
import Test.Hspec

base :: GameState
base = withTrack allRegions (setUp 3 Advanced 9)

-- | A board where only the listed regions hold followers.
board :: [(Region, [(Faction, Int)])] -> GameState
board rs = foldr (\(r, fs) -> withRegion r fs) cleared rs
  where
    cleared = foldr (\r -> withRegion r []) base allRegions

-- | Seat 0 holds these cards, and the other seats' discard piles show these
-- cards on top.
withPiles :: [Card] -> [[Card]] -> GameState -> GameState
withPiles hand piles g =
  g
    { hands = Map.insert (Seat 0) hand (hands g)
    , discards = Map.fromList (zip (seats (numPlayers g)) ([] : piles))
    }

-- | Regions an effect places followers into or returns them from.
touched :: Effect -> [Region]
touched e = nub $ case e of
  PlaceFollowers ps -> map fst ps
  Adjust cs -> [r | c <- cs, let r = case c of Put x _ -> x; Take x _ -> x]
  SwapFollowers (a, _) (b, _) -> [a, b]
  MoveFollowers a b _ -> [a, b]
  _ -> []

spec :: Spec
spec = do
  describe "Spy (§7.1)" $ do
    it "copies the card on top of another player's discard pile" $ do
      let g = withPiles [Spy] [[Aid, March], [Dispute]] (board [(Moray, [(Welsh, 1)]), (Devon, [(Scots, 1)])])
          copied = sort (nub [c | Copy c _ <- cardEffects Spy g])
      copied `shouldBe` [Aid, Dispute]

    it "cannot copy its own player's pile, or a Spy (house ruling C11)" $ do
      let g = (withPiles [Spy] [[Spy], []] base) {discards = Map.fromList [(Seat 0, [Aid]), (Seat 1, [Spy])]}
      cardEffects Spy g `shouldBe` [NoEffect]

    it "has no effect when no other player has played a card" $
      cardEffects Spy (withPiles [Spy] [[], []] base) `shouldBe` [NoEffect]

    it "offers every legal way to resolve the copied card" $ do
      let g = withPiles [Spy] [[Assemble], []] base
      [e | Copy Assemble e <- cardEffects Spy g] `shouldBe` cardEffects Assemble g

    it "places a negotiation disc from its own player's supply (D5)" $ do
      let g = withPiles [Spy] [[Negotiate], []] base
          g' = apply (Play Spy (Copy Negotiate (SwapRegionCards 1 2 (Just Moray))) (firstSummon g)) g
      negotiationDiscs g' Map.! Seat 0 `shouldBe` 0
      negotiationDiscs g' Map.! Seat 1 `shouldBe` 1

    it "copying Manoeuvre cannot undo another player's Manoeuvre (house ruling C12)" $ do
      let g0 = board [(Moray, [(Scots, 1)]), (Devon, [(Welsh, 1)]), (Essex, [(English, 2)])]
          g1 = (withPiles [Manoeuvre] [[], [Spy]] g0) {toAct = Seat 0}
          swap = SwapFollowers (Moray, [Scots]) (Devon, [Welsh])
          back = SwapFollowers (Moray, [Welsh]) (Devon, [Scots])
          g2 = apply (Play Manoeuvre swap (Just (Essex, English))) g1
          g3 = g2 {hands = Map.insert (Seat 1) [Spy] (hands g2)}
          copies = [e | Copy Manoeuvre e <- cardEffects Spy g3]
      copies `shouldNotBe` []
      back `elem` copies `shouldBe` False

    it "a Manoeuvre cannot undo another player's Spy that copied Manoeuvre (house ruling C12)" $ do
      let g0 = board [(Moray, [(Scots, 1)]), (Devon, [(Welsh, 1)]), (Essex, [(English, 2)])]
          g1 = (withPiles [Spy] [[Manoeuvre], []] g0) {hands = Map.fromList [(Seat 0, [Spy]), (Seat 1, [Manoeuvre])]}
          swap = SwapFollowers (Moray, [Scots]) (Devon, [Welsh])
          g2 = apply (Play Spy (Copy Manoeuvre swap) (Just (Essex, English))) g1
      toAct g2 `shouldBe` Seat 1
      SwapFollowers (Moray, [Welsh]) (Devon, [Scots]) `elem` cardEffects Manoeuvre g2 `shouldBe` False

  describe "Ambush (§7.2)" $ do
    it "places two Scots in a region, then returns a follower from it" $ do
      let g = withPiles [Ambush] [[], []] (board [(Devon, [(English, 1)])])
          g' = apply (Play Ambush (Adjust [Put Devon Scots, Put Devon Scots, Take Devon English]) (Just (Devon, Scots))) g
      followersIn Devon g' `shouldBe` poolFromList [(Scots, 1)]
      count English (supply g') `shouldBe` count English (supply g) + 1

    it "may return one of the Scots just placed" $
      Adjust [Put Moray Scots, Put Moray Scots, Take Moray Scots] `elem` cardEffects Ambush (board [])

    it "places as many Scots as the supply holds" $ do
      let g = withSupply [(Scots, 1), (Welsh, 5)] (board [])
      cardEffects Ambush g `shouldContain` [Adjust [Put Moray Scots, Take Moray Scots]]

    it "only returns a follower when the supply has no Scots" $ do
      let g = withSupply [(Welsh, 5)] (board [(Devon, [(English, 1)])])
      cardEffects Ambush g `shouldBe` [Adjust [Take Devon English]]

    it "never uses a region with a disc (§4.3)" $ do
      let g = withHolder Moray (Controlled Scots) (board [])
      concatMap touched (cardEffects Ambush g) `shouldNotContain` [Moray]

  describe "March (§7.3)" $ do
    it "moves two followers from one region to one bordering region" $ do
      let g = board [(Moray, [(Scots, 1), (Welsh, 1)])]
      cardEffects March g `shouldBe` [MoveFollowers Moray Strathclyde [Scots, Welsh]]
      followersIn Strathclyde (applyEffect (Seat 0) (MoveFollowers Moray Strathclyde [Scots, Welsh]) g)
        `shouldBe` poolFromList [(Scots, 1), (Welsh, 1)]

    it "moves one follower if no region holds two" $
      cardEffects March (board [(Moray, [(Scots, 1)])]) `shouldBe` [MoveFollowers Moray Strathclyde [Scots]]

    it "cannot move into a region with a disc, and otherwise has no effect" $ do
      let g = withHolder Strathclyde Unstable (board [(Moray, [(Scots, 2)])])
      cardEffects March g `shouldBe` [NoEffect]

  describe "Plot (§7.4)" $ do
    it "can never be played" $ do
      let g = withPiles [Plot] [[], []] base
      legalMoves g `shouldBe` [Pass]

    it "counts as a follower of the faction that wins its holder the coronation" $ do
      -- Without Plot, Seat 2 has more Scots. With it, Seat 1 has as many,
      -- and more Welsh.
      let g = withHands [[Plot], [], []] (withCourts [[(Welsh, 2)], [(Scots, 1)], []] scotsThenWelsh)
      fmap resultWinners (score g) `shouldBe` Just [Seat 0]
      (score g >>= resultPlot) `shouldBe` Just (Seat 0, Scots)

    it "wins a tie that remains after both faction steps, in place of the last tiebreak (D12)" $ do
      let g =
            (withHands [[], [Plot], []] $ withCourts [[(Scots, 2), (Welsh, 1)], [(Scots, 1), (Welsh, 1)], []] scotsThenWelsh)
              {lastPlayedAt = Map.fromList [(Seat 0, 1), (Seat 1, 9)]}
      -- Seat 0 has more Scots without Plot. With it the seats tie, and Seat 0
      -- stopped playing earlier, so D1 alone would give Seat 0 the win.
      fmap resultWinners (score (g {hands = Map.empty})) `shouldBe` Just [Seat 0]
      fmap resultWinners (score g) `shouldBe` Just [Seat 1]
      (score g >>= resultPlot) `shouldBe` Just (Seat 1, Scots)
      explainResult g `shouldContain` ["Seat 2 reveals Plot, which counts as a Scottish follower in their court."]
      explainResult g `shouldContain` ["Still tied, and Seat 2 holds Plot, which wins the tie (§7.4).", "Seat 2 wins."]

    it "does not count in an invasion (D2)" $ do
      let g =
            withHands [[], [Plot], []] $
              withCourts [[(Scots, 1), (Welsh, 1), (English, 1)], [(Scots, 1), (Welsh, 1)], []] $
                resolvedAs [(Moray, Unstable), (Devon, Unstable), (Essex, Unstable)] base
      ended g `shouldBe` Just Invasion
      fmap resultWinners (score g) `shouldBe` Just [Seat 0]
      (score g >>= resultPlot) `shouldBe` Nothing

    it "wins for its holder's team in a four-player game (§8.3)" $ do
      let g4 = withTrack allRegions (setUp 4 Advanced 9)
          g =
            (withHands [[], [], [], [Plot]] $ withCourts [[(Scots, 2), (Welsh, 1)], [], [], [(Scots, 1), (Welsh, 1)]] (scotsThenWelsh' g4))
              {lastPlayedAt = Map.fromList [(Seat 0, 1), (Seat 3, 9)]}
      fmap (sort . resultWinners) (score g) `shouldBe` Just [Seat 1, Seat 3]

  describe "Aid (§7.5)" $ do
    it "places two followers of the faction with the most in the supply" $ do
      let g = withSupply [(Scots, 3), (Welsh, 5), (English, 1)] (board [])
      cardEffects Aid g `shouldBe` [PlaceFollowers [(r, Welsh), (r, Welsh)] | r <- allRegions]

    it "lets the player choose between tied factions" $ do
      let g = withSupply [(Scots, 4), (Welsh, 4)] (board [])
      nub [f | PlaceFollowers ((_, f) : _) <- cardEffects Aid g] `shouldBe` [Scots, Welsh]

    it "places one if only one is left" $
      cardEffects Aid (withSupply [(English, 1)] (board [])) `shouldBe` [PlaceFollowers [(r, English)] | r <- allRegions]

  describe "Influence (§7.6)" $ do
    it "swaps an English follower for two non-English followers in another region" $ do
      let g = board [(Moray, [(English, 1)]), (Devon, [(Scots, 1), (Welsh, 1)])]
      cardEffects Influence g `shouldBe` [SwapFollowers (Moray, [English]) (Devon, [Scots, Welsh])]

    it "swaps one for one if no full swap is possible" $ do
      let g = board [(Moray, [(English, 1)]), (Devon, [(Welsh, 1)])]
      cardEffects Influence g `shouldBe` [SwapFollowers (Moray, [English]) (Devon, [Welsh])]

    it "has no effect without an English follower" $
      cardEffects Influence (board [(Devon, [(Welsh, 3)])]) `shouldBe` [NoEffect]

  describe "Dispute (§7.7)" $ do
    it "swaps a Welsh follower for a non-Welsh follower in any other region" $ do
      let g = board [(Moray, [(Welsh, 1)]), (Devon, [(Scots, 1), (Welsh, 2)])]
      cardEffects Dispute g `shouldBe` [SwapFollowers (Moray, [Welsh]) (Devon, [Scots])]

  describe "Edict (§7.8)" $ do
    it "swaps two Scots for two non-Scots in a bordering region" $ do
      let g = board [(Moray, [(Scots, 2)]), (Strathclyde, [(Welsh, 1), (English, 1)]), (Devon, [(Welsh, 2)])]
      cardEffects Edict g `shouldBe` [SwapFollowers (Moray, [Scots, Scots]) (Strathclyde, [Welsh, English])]

    it "falls back to two for one or one for two" $ do
      let g = board [(Moray, [(Scots, 2)]), (Strathclyde, [(Welsh, 1)])]
      cardEffects Edict g `shouldBe` [SwapFollowers (Moray, [Scots, Scots]) (Strathclyde, [Welsh])]

    it "falls back to one for one, still between bordering regions (house ruling C14)" $ do
      let g = board [(Moray, [(Scots, 1)]), (Strathclyde, [(Welsh, 1)]), (Devon, [(English, 2)])]
      cardEffects Edict g `shouldBe` [SwapFollowers (Moray, [Scots]) (Strathclyde, [Welsh])]

  describe "Resist (§7.9)" $ do
    it "places two non-Scots where Scottish Support could, in any mix" $
      sort (cardEffects Resist (board []))
        `shouldBe` sort [PlaceFollowers [(Strathclyde, a), (Strathclyde, b)] | (a, b) <- [(Welsh, Welsh), (Welsh, English), (English, English)]]

  describe "Quell (§7.10)" $ do
    it "returns a Welsh follower, then places two followers in that region" $ do
      let g = board [(Devon, [(Welsh, 1)])]
      cardEffects Quell g `shouldContain` [Adjust [Take Devon Welsh, Put Devon Welsh, Put Devon Welsh]]
      nub (concatMap touched (cardEffects Quell g)) `shouldBe` [Devon]

    it "only places when no eligible region has a Welsh follower" $ do
      let effects = cardEffects Quell (board [])
      nub (concatMap touched effects) `shouldBe` [Lancaster, Warwick, Devon]
      [cs | Adjust cs <- effects, any isTake cs] `shouldBe` []

  describe "Suppress (§7.11)" $ do
    it "returns an English follower and another, then places one" $ do
      let g = board [(Devon, [(English, 1), (Scots, 1)])]
          effects = cardEffects Suppress g
      effects `shouldContain` [Adjust [Take Devon English, Take Devon Scots, Put Devon Welsh]]
      all (\e -> touched e == [Devon]) effects `shouldBe` True

    it "returns only the English follower if it is alone, then places one (D7)" $ do
      let g = board [(Devon, [(English, 1)]), (Warwick, [(Scots, 3)])]
      nub [take 1 cs | Adjust cs <- cardEffects Suppress g] `shouldBe` [[Take Devon English]]

    it "returns another follower only when no eligible region has an English one" $ do
      let g = board [(Warwick, [(Scots, 3)])]
      nub [take 1 cs | Adjust cs <- cardEffects Suppress g] `shouldBe` [[Take Warwick Scots]]

    it "only places when eligible regions are empty" $
      [cs | Adjust cs <- cardEffects Suppress (board []), any isTake cs] `shouldBe` []

  describe "Muster (§7.12)" $
    it "returns a Scottish follower, then places two followers in that region" $ do
      let g = board [(Strathclyde, [(Scots, 1)])]
      cardEffects Muster g `shouldContain` [Adjust [Take Strathclyde Scots, Put Strathclyde Welsh, Put Strathclyde English]]

  describe "the advanced game" $
    it "always ends, and never gains or loses a follower" $
      mapM_
        ( \seed -> do
            let g0 = setUp (2 + seed `mod` 3) Advanced seed
                states = randomGame (mkStdGen seed) g0
            ended (last states) `shouldNotBe` Nothing
            map followerTotal states `shouldSatisfy` all (== followerTotal g0)
        )
        [1 .. 40]
  where
    isTake (Take _ _) = True
    isTake _ = False
    -- The Scots control 3 regions and the Welsh 2; the others are unstable.
    scotsThenWelsh = scotsThenWelsh' base
    scotsThenWelsh' g =
      resolvedAs
        ( [(r, Controlled Scots) | r <- [Moray, Strathclyde, Lancaster]]
            <> [(r, Controlled Welsh) | r <- [Gwynedd, Devon]]
            <> [(Northumbria, Unstable), (Warwick, Unstable), (Essex, Controlled English)]
        )
        g
