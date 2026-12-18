-- | What one seat sees of a game. In the basic game every hand is public:
-- everyone starts with the same eight cards and plays them face up. In the
-- advanced game, hands other than the viewer's are hidden until the game
-- ends (§3.1), when every hand is shown, so a Plot can be seen.
module KingIsDead.Server.View
  ( viewFor
  ) where

import Data.Aeson
import Data.Map.Strict qualified as Map
import KingIsDead
import KingIsDead.Server.Game
import KingIsDead.Server.Wire ()

viewFor :: Maybe Seat -> Game -> Value
viewFor viewer game =
  object
    [ "id" .= gameId game
    , "version" .= gameVersion game
    , "seed" .= gameSeed game
    , "viewer" .= viewer
    , "mode" .= mode g
    , "toAct" .= toAct g
    , "ended" .= ended g
    , "result" .= fmap result (score g)
    , "explanation" .= explainResult g
    , "players" .= [player s kind | (s, kind) <- zip (seats (numPlayers g)) (gamePlayers game)]
    , "regions" .= [region r rs | (r, rs) <- Map.toAscList (regions g)]
    , "track" .= [space i c | (i, c) <- Map.toAscList (track g)]
    , "supply" .= supply g
    , "instabilityDiscsLeft" .= (3 - instabilityOnBoard g)
    , "log" .= [logEntry e | e <- reverse (gameLog game)]
    ]
  where
    g = gameState game
    showHand s = mode g == Basic || viewer == Just s || ended g /= Nothing
    player s kind =
      let hand = Map.findWithDefault [] s (hands g)
       in object
            [ "seat" .= s
            , "kind" .= kind
            , "court" .= Map.findWithDefault emptyPool s (courts g)
            , "handSize" .= length hand
            , "hand" .= if showHand s then Just hand else Nothing
            , "discards" .= Map.findWithDefault [] s (discards g)
            , "negotiationDiscs" .= Map.findWithDefault 0 s (negotiationDiscs g)
            ]
    region r rs = object ["region" .= r, "holder" .= holder rs, "followers" .= followers rs]
    space i c =
      object
        [ "space" .= i
        , "region" .= rcRegion c
        , "faceUp" .= rcFaceUp c
        , "negotiated" .= rcNegotiated c
        , "contested" .= (Just i == contestedSlot g)
        ]
    result r =
      object
        [ "ending" .= resultEnding r
        , "factionRanking" .= resultRanking r
        , "winners" .= resultWinners r
        ]
    logEntry e = object ["seat" .= logSeat e, "text" .= logText e]
