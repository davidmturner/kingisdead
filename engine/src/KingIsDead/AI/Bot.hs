-- | Computer players by name, and playing whole games between them.
module KingIsDead.AI.Bot
  ( Bot (..)
  , botMove
  , playBots
  ) where

import KingIsDead.AI.Greedy (greedyMove)
import KingIsDead.AI.Mcts (defaultMcts, mctsMove)
import KingIsDead.AI.Random (randomMove)
import KingIsDead.Apply (applyLegal)
import KingIsDead.Hidden (redeal)
import KingIsDead.Types
import System.Random (StdGen)

data Bot = RandomBot | GreedyBot | MctsBot
  deriving (Eq, Show, Read, Enum, Bounded)

-- | The bot's move for the seat to act. 'Nothing' once the game has ended.
--
-- No bot uses cards it could not have seen. The random player looks only at
-- its own hand. The greedy player decides on a random redeal of the cards it
-- cannot see, and tree search on one for each move ("KingIsDead.Hidden").
botMove :: Bot -> GameState -> StdGen -> Maybe (Move, StdGen)
botMove RandomBot g gen = randomMove g gen
botMove GreedyBot g gen =
  let (g', gen') = redeal (toAct g) g gen
   in (\m -> (m, gen')) <$> greedyMove g'
botMove MctsBot g gen = mctsMove defaultMcts g gen

-- | Play a game to the end with a bot in each seat, in seat order. Returns
-- every state, first to last.
playBots :: [Bot] -> StdGen -> GameState -> [GameState]
playBots bots gen g = case botMove (bots !! s) g gen of
  Nothing -> [g]
  Just (m, gen') -> g : playBots bots gen' (applyLegal m g)
  where
    Seat s = toAct g
