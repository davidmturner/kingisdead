module ScoreSpec (spec) where

import Data.Map.Strict qualified as Map
import Fixtures
import KingIsDead
import Test.Hspec

-- | A coronation where the Scots and the Welsh control three regions each,
-- and the Scots won most recently (space 8). The English control one.
scotsFirst :: Int -> GameState
scotsFirst n =
  resolvedAs
    [ (Moray, Controlled Scots)
    , (Gwynedd, Controlled Welsh)
    , (Essex, Controlled English)
    , (Devon, Controlled Welsh)
    , (Strathclyde, Controlled Scots)
    , (Warwick, Controlled Welsh)
    , (Lancaster, Unstable)
    , (Northumbria, Controlled Scots)
    ]
    (setUp n Basic 1)

-- | The Welsh, then the Scots, then the English, by number of regions, as in
-- the rulebook's worked example (§5.3).
welshFirst :: GameState
welshFirst =
  resolvedAs
    [ (Moray, Controlled Scots)
    , (Gwynedd, Controlled Welsh)
    , (Essex, Controlled English)
    , (Devon, Controlled Welsh)
    , (Strathclyde, Controlled Scots)
    , (Warwick, Controlled Welsh)
    , (Lancaster, Unstable)
    , (Northumbria, Controlled Welsh)
    ]
    (setUp 3 Basic 1)

winners :: GameState -> [Seat]
winners = maybe [] resultWinners . score

spec :: Spec
spec = do
  describe "faction power (§5.3 step 2)" $ do
    it "ranks by controlled regions" $
      factionRanking welshFirst `shouldBe` [[Welsh], [Scots], [English]]

    it "breaks a tie in favour of the faction that won most recently" $ do
      factionRanking (scotsFirst 3) `shouldBe` [[Scots], [Welsh], [English]]
      let g' =
            resolvedAs
              [ (Moray, Controlled Scots)
              , (Gwynedd, Controlled Welsh)
              , (Essex, Controlled English)
              , (Devon, Controlled Scots)
              , (Strathclyde, Controlled Welsh)
              , (Warwick, Controlled Scots)
              , (Lancaster, Unstable)
              , (Northumbria, Controlled Welsh)
              ]
              (setUp 3 Basic 1)
      -- Three regions each again, but now the Welsh won last.
      factionRanking g' `shouldBe` [[Welsh], [Scots], [English]]

    it "leaves two factions that never won in the same tier" $ do
      let g =
            resolvedAs
              ( [(r, Controlled English) | r <- [Moray, Gwynedd, Essex, Devon, Strathclyde, Warwick]]
                  <> [(Lancaster, Unstable), (Northumbria, Unstable)]
              )
              (setUp 2 Basic 1)
      factionRanking g `shouldBe` [[English], [Scots, Welsh]]

  describe "coronation (§5.3)" $ do
    it "is won by the most followers of the most powerful faction" $
      winners (withCourts [[(Welsh, 2)], [(Welsh, 3)], [(Scots, 5)]] welshFirst)
        `shouldBe` [Seat 1]

    it "breaks a tie with the second most powerful faction (the rulebook example)" $
      winners (withCourts [[(Welsh, 3), (Scots, 1)], [(Welsh, 3), (Scots, 2)], []] welshFirst)
        `shouldBe` [Seat 1]

    it "then goes to whoever stopped playing cards earliest (rules D1)" $ do
      let g =
            (withCourts [[(Welsh, 3)], [(Welsh, 3)], [(Welsh, 3)]] welshFirst)
              { lastPlayedAt = Map.fromList [(Seat 0, 21), (Seat 1, 22), (Seat 2, 17)]
              }
      winners g `shouldBe` [Seat 2]

    it "ignores cards left in hand for that tiebreak (rules D1)" $ do
      -- Seat 0 still holds cards but stopped playing earlier than seat 1.
      let g =
            (withCourts [[(Welsh, 3)], [(Welsh, 3)], []] welshFirst)
              { hands = Map.fromList [(Seat 0, [Assemble, Negotiate]), (Seat 1, []), (Seat 2, [])]
              , lastPlayedAt = Map.fromList [(Seat 0, 12), (Seat 1, 19)]
              }
      winners g `shouldBe` [Seat 0]

    it "treats a player who never played as stopping earliest (house ruling C9)" $ do
      let g =
            (withCourts [[(Welsh, 3)], [(Welsh, 3)], []] welshFirst)
              { lastPlayedAt = Map.fromList [(Seat 0, 4)]
              }
      winners g `shouldBe` [Seat 1]

    it "skips the second-faction step when that rank is shared (house ruling C8)" $ do
      let g =
            resolvedAs
              ( [(r, Controlled English) | r <- [Moray, Gwynedd, Essex, Devon, Strathclyde, Warwick]]
                  <> [(Lancaster, Unstable), (Northumbria, Unstable)]
              )
              (setUp 2 Basic 1)
          g' =
            (withCourts [[(English, 2), (Scots, 4)], [(English, 2), (Welsh, 1)]] g)
              { lastPlayedAt = Map.fromList [(Seat 0, 16), (Seat 1, 15)]
              }
      winners g' `shouldBe` [Seat 1]

    it "is shared if every tiebreak fails (house ruling C9)" $
      winners (withCourts [[(Welsh, 3)], [(Welsh, 3)], []] welshFirst)
        `shouldBe` [Seat 0, Seat 1]

  describe "invasion (§5.2)" $ do
    let invaded =
          resolvedAs
            [(Moray, Unstable), (Gwynedd, Unstable), (Essex, Unstable)]
            (setUp 3 Basic 1)

    it "ends the game as an invasion" $
      fmap resultEnding (score invaded) `shouldBe` Just Invasion

    it "is won by the most complete sets" $
      winners
        ( withCourts
            [ [(Scots, 2), (Welsh, 2), (English, 2)]
            , [(Scots, 6), (Welsh, 1), (English, 1)]
            , [(Scots, 1), (Welsh, 1), (English, 1)]
            ]
            invaded
        )
        `shouldBe` [Seat 0]

    it "breaks a tie in favour of whoever most recently played an action card" $ do
      let g =
            ( withCourts
                [[(Scots, 1), (Welsh, 1), (English, 1)], [(Scots, 1), (Welsh, 1), (English, 1)], []]
                invaded
            )
              { lastPlayedAt = Map.fromList [(Seat 0, 9), (Seat 1, 11), (Seat 2, 12)]
              }
      winners g `shouldBe` [Seat 1]

  describe "four players (§8)" $ do
    it "pairs players sitting opposite" $ do
      teams `shouldBe` [[Seat 0, Seat 2], [Seat 1, Seat 3]]
      teammate 4 (Seat 1) `shouldBe` Just (Seat 3)
      teammate 3 (Seat 1) `shouldBe` Nothing

    it "combines teammates' courts in an invasion (§8.2)" $ do
      let g =
            withCourts
              [ [(Scots, 2)]
              , [(Scots, 1), (Welsh, 1)]
              , [(Welsh, 2), (English, 2)]
              , [(English, 1)]
              ]
              (resolvedAs [(Moray, Unstable), (Gwynedd, Unstable), (Essex, Unstable)] (setUp 4 Basic 1))
      winners g `shouldBe` [Seat 0, Seat 2]

    it "breaks an invasion tie in favour of the team that last played a card" $ do
      let set1 = [(Scots, 1), (Welsh, 1), (English, 1)]
          g =
            ( withCourts [set1, set1, [], []] $
                resolvedAs [(Moray, Unstable), (Gwynedd, Unstable), (Essex, Unstable)] (setUp 4 Basic 1)
            )
              { lastPlayedAt = Map.fromList [(Seat 0, 5), (Seat 1, 6), (Seat 2, 14), (Seat 3, 13)]
              }
      winners g `shouldBe` [Seat 0, Seat 2]

    it "crowns the player with the most of the strongest faction, with their teammate (§8.3)" $
      winners (withCourts [[(Scots, 1)], [(Scots, 4)], [(Scots, 3)], []] (scotsFirst 4))
        `shouldBe` [Seat 1, Seat 3]

    it "goes to the team that stopped playing cards earliest when still tied (D1, house ruling C10)" $ do
      let g =
            (withCourts [[(Scots, 2)], [(Scots, 2)], [], []] (scotsFirst 4))
              { lastPlayedAt = Map.fromList [(Seat 0, 10), (Seat 1, 12), (Seat 2, 16), (Seat 3, 13)]
              }
      -- Team 0+2 last played at 16; team 1+3 last played at 13, earlier.
      winners g `shouldBe` [Seat 1, Seat 3]
