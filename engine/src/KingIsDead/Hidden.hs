-- | What a player cannot see. In the advanced game each player's cunning
-- cards are dealt secretly, and the cards left over go back to the box
-- unseen (§3.1). Everything else is open: the board, every court, and each
-- card as it is played (§4.3).
--
-- Computer players use 'redeal' so that they never act on cards they could
-- not have seen.
module KingIsDead.Hidden
  ( unseenCards
  , redeal
  ) where

import Data.List ((\\))
import Data.Map.Strict qualified as Map
import KingIsDead.Setup (shuffle)
import KingIsDead.Types
import System.Random (RandomGen)

-- | The cunning cards this seat has not seen: neither in its own hand nor
-- played by anyone. Each is in another player's hand or in the box. Empty in
-- the basic game, where nothing is hidden.
unseenCards :: Seat -> GameState -> [Card]
unseenCards seat g = case mode g of
  Basic -> []
  Advanced -> cunningCards \\ (own <> played)
  where
    own = Map.findWithDefault [] seat (hands g)
    played = concat (Map.elems (discards g))

-- | A state this seat cannot tell apart from the real one. Every other
-- player keeps their basic cards, which everyone can work out, and gets as
-- many cunning cards as they really hold, dealt at random from the cards
-- this seat has not seen. The basic game is returned unchanged.
redeal :: RandomGen r => Seat -> GameState -> r -> (GameState, r)
redeal seat g gen = case mode g of
  Basic -> (g, gen)
  Advanced ->
    let (deck, gen') = shuffle (unseenCards seat g) gen
     in (g {hands = Map.fromList (deal deck (Map.toList (hands g)))}, gen')
  where
    deal _ [] = []
    deal deck ((s, hand) : rest)
      | s == seat = (s, hand) : deal deck rest
      | otherwise =
          let known = filter (`notElem` cunningCards) hand
              n = length hand - length known
              (dealt, deck') = splitAt n deck
           in (s, known <> dealt) : deal deck' rest
