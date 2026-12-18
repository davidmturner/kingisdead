-- | The strongest computer player: Monte Carlo tree search.
--
-- The basic game hides nothing and has no chance after setup, so a plain
-- search tree works. Each seat scores results from its own point of view
-- (max-n), which suits three and four players as well as two.
--
-- The search looks only at the best few moves of each position, as the
-- evaluator ranks them, plus passing: an opening position has thousands of
-- legal moves. From a new position it plays a short stretch of random moves,
-- then scores the result with the evaluator.
module KingIsDead.AI.Mcts
  ( MctsConfig (..)
  , defaultMcts
  , mctsMove
  , candidateMoves
  ) where

import Data.List (maximumBy, sortOn)
import Data.Map.Strict qualified as Map
import Data.Ord (Down (..), comparing)
import KingIsDead.AI.Evaluate (evaluate)
import KingIsDead.AI.Random (randomMove)
import KingIsDead.Apply (applyLegal)
import KingIsDead.Effects (applyEffect)
import KingIsDead.Moves
import KingIsDead.Score (GameResult (..), score)
import KingIsDead.Types
import System.Random (RandomGen)

data MctsConfig = MctsConfig
  { mctsIterations :: Int
  -- ^ How many times to walk the tree. More is stronger and slower.
  , mctsCandidates :: Int
  -- ^ How many of each position's best moves to consider, besides passing.
  , mctsPlayout :: Int
  -- ^ How many random moves to play from a new position before scoring it.
  , mctsExplore :: Double
  -- ^ How much to favour moves tried less often.
  , mctsTemperature :: Double
  -- ^ How sharply evaluator scores turn into expected wins.
  }
  deriving (Eq, Show)

defaultMcts :: MctsConfig
defaultMcts = MctsConfig {mctsIterations = 150, mctsCandidates = 8, mctsPlayout = 6, mctsExplore = 0.7, mctsTemperature = 1.0}

-- | A node of the search tree. Rewards are kept for every seat, so each
-- seat can pick its own best move.
data Node = Node
  { visits :: !Int
  , rewards :: !(Map.Map Seat Double)
  , children :: !(Maybe [(Move, Node)])
  -- ^ 'Nothing' until the node is visited a second time.
  }

emptyNode :: Node
emptyNode = Node 0 Map.empty Nothing

-- | The move the search likes best: the one it tried most often. Returns
-- 'Nothing' once the game has ended.
mctsMove :: RandomGen g => MctsConfig -> GameState -> g -> Maybe (Move, g)
mctsMove cfg g gen0
  | Just _ <- ended g = Nothing
  | [m] <- candidateMoves cfg g = Just (m, gen0)
  | otherwise =
      let (root, gen) = go (mctsIterations cfg) (emptyNode {children = Just (fresh cfg g)}) gen0
       in case maybe [] id (children root) of
            [] -> Nothing
            cs -> Just (fst (maximumBy (comparing (visits . snd)) cs), gen)
  where
    go 0 node gen = (node, gen)
    go n node gen = let (node', _, gen') = walk cfg g node gen in go (n - 1) node' gen'

fresh :: MctsConfig -> GameState -> [(Move, Node)]
fresh cfg g = [(m, emptyNode) | m <- candidateMoves cfg g]

-- | One walk down the tree: pick moves by UCB until reaching a new position,
-- estimate it, and add the estimate to every node passed.
walk :: RandomGen r => MctsConfig -> GameState -> Node -> r -> (Node, Map.Map Seat Double, r)
walk cfg g node gen
  | Just _ <- ended g = finish (outcome g) gen
  | visits node == 0 = let (r, gen') = playout cfg g gen in finish r gen'
  | otherwise =
      let cs = maybe (fresh cfg g) id (children node)
          i = pick cfg (toAct g) (visits node) cs
          (m, child) = cs !! i
          (child', r, gen') = walk cfg (applyLegal m g) child gen
          cs' = take i cs <> [(m, child')] <> drop (i + 1) cs
       in (record r node {children = Just cs'}, r, gen')
  where
    finish r gen' = (record r node, r, gen')

record :: Map.Map Seat Double -> Node -> Node
record r node = node {visits = visits node + 1, rewards = Map.unionWith (+) r (rewards node)}

-- | The child to visit: any not yet tried, in order of promise, otherwise
-- the best by upper confidence bound for the seat to act.
pick :: MctsConfig -> Seat -> Int -> [(Move, Node)] -> Int
pick cfg seat parentVisits cs = case [i | (i, (_, c)) <- zip [0 ..] cs, visits c == 0] of
  (i : _) -> i
  [] -> fst (maximumBy (comparing snd) (zip [0 ..] (map (ucb . snd) cs)))
  where
    ucb c =
      Map.findWithDefault 0 seat (rewards c) / fromIntegral (visits c)
        + mctsExplore cfg * sqrt (log (fromIntegral parentVisits) / fromIntegral (visits c))

-- | Each seat's share of a finished game: 1 split among the winners.
outcome :: GameState -> Map.Map Seat Double
outcome g = case score g of
  Just r ->
    let share = 1 / fromIntegral (max 1 (length (resultWinners r)))
     in Map.fromList [(s, if s `elem` resultWinners r then share else 0) | s <- seats (numPlayers g)]
  Nothing -> Map.empty

-- | Play a few random moves, then turn the evaluator's scores into each
-- seat's expected share of a win.
playout :: RandomGen r => MctsConfig -> GameState -> r -> (Map.Map Seat Double, r)
playout cfg g0 = go (mctsPlayout cfg) g0
  where
    go k g gen
      | Just _ <- ended g = (outcome g, gen)
      | k <= 0 = (estimate cfg g, gen)
      | otherwise = case randomMove g gen of
          Just (m, gen') -> go (k - 1) (applyLegal m g) gen'
          Nothing -> (estimate cfg g, gen)

-- | Softmax of the evaluator's scores: shares that add up to 1.
estimate :: MctsConfig -> GameState -> Map.Map Seat Double
estimate cfg g = Map.fromList [(s, e / weightSum) | (s, e) <- weights]
  where
    ss = seats (numPlayers g)
    values = [(s, evaluate s g / mctsTemperature cfg) | s <- ss]
    top = maximum (map snd values)
    weights = [(s, exp (v - top)) | (s, v) <- values]
    weightSum = sum (map snd weights)

-- | Passing, and the best few plays for the seat to act, best first. Each
-- card and effect is paired with its best summon, as the greedy player does.
candidateMoves :: MctsConfig -> GameState -> [Move]
candidateMoves cfg g
  | Just _ <- ended g = []
  | otherwise = Pass : take (mctsCandidates cfg) (map fst (sortOn (Down . snd) plays))
  where
    seat = toAct g
    value m = evaluate seat (applyLegal m g)
    plays =
      [ maximumBy (comparing snd) [(m, value m) | s <- summonOptions (applyEffect seat effect g), let m = Play card effect s]
      | (card, effect) <- legalPlays g
      ]
