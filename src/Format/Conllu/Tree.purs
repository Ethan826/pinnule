-- | The basic tree of a sentence whose HEADs all name a word or 0 (the
-- | CoNLL-U Format specification; P2-T06 ruling 1): some word must be
-- | the root, with HEAD 0, and every word must reach the root by its
-- | heads. A word whose heads lead back to itself is on a cycle; one whose
-- | heads lead into a cycle it is not on is unreachable.
-- |
-- | Both are found in one pass, linear in the words (P2-T06 review F10).
-- | The root's reach is a breadth-first search through dependents, each
-- | followed once. Each word it misses has one head, so those words make
-- | a functional graph, and its cycles are what remains once the words no
-- | missed word depends on are peeled off, layer by layer, each word's
-- | head followed once: Kahn's algorithm (Kahn, "Topological sorting of
-- | large networks", CACM 5(11), 1962), which leaves exactly the words on
-- | a cycle. Both loops are tail calls, so a chain of any length ends in
-- | constant stack.
module Format.Conllu.Tree
  ( Headed
  , treeFailures
  , treeSteps
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldl)
import Data.Map (Map)
import Data.Map as Map
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Set (Set)
import Data.Set as Set
import Data.Tuple (Tuple(..))
import Domain.Dependencies (Head, WordId, rootHead, wordHead)
import Format.Conllu.Failure (ConlluFailure, Field(..), failureAt)

-- | A word's line, ID and HEAD.
type Headed = { line ∷ Int, id ∷ WordId, head ∷ Head }

-- | What the pass finds: the words the root reaches and the words peeled
-- | off the rest, each as the head it is to its dependents, and how many
-- | dependents and heads it followed.
type Found = { reached ∷ Set Head, peeled ∷ Set Head, steps ∷ Int }

-- | The words met so far and how many links were followed.
type Visited = { seen ∷ Set Head, steps ∷ Int }

-- | The words peeled so far, the count of unpeeled dependents of each
-- | word, and how many heads were followed.
type Peeling = { peeled ∷ Set Head, counts ∷ Map Head Int, steps ∷ Int }

noRoot ∷ String
noRoot = "no word has HEAD 0; a sentence has a root"

onCycle ∷ String
onCycle = "the word's heads lead back to it, a cycle"

unreachable ∷ String
unreachable = "the word's heads never reach the root"

-- | No root, named once for the document; or each word that does not
-- | reach the root, in order.
treeFailures ∷ Array Headed → Array ConlluFailure
treeFailures words =
  if Array.any isRoot words then Array.mapMaybe (failureOf found) words
  else [ failureAt 0 HeadField noRoot ]
  where
  found = foundIn words

-- | How many dependents and heads the pass follows: at most one of each
-- | for every word.
treeSteps ∷ Array Headed → Int
treeSteps words = (foundIn words).steps

-- | The word's failure: none if the root reaches it.
failureOf ∷ Found → Headed → Maybe ConlluFailure
failureOf found word = failureAs found word (wordHead word.id)

-- | The word's failure, given the head it is to its dependents.
failureAs ∷ Found → Headed → Head → Maybe ConlluFailure
failureAs found word self
  | Set.member self found.reached = Nothing
  | Set.member self found.peeled =
      Just (failureAt word.line HeadField unreachable)
  | otherwise = Just (failureAt word.line HeadField onCycle)

isRoot ∷ Headed → Boolean
isRoot word = word.head == rootHead

-- | The root's reach, then the rest peeled.
foundIn ∷ Array Headed → Found
foundIn words =
  { reached: visited.seen
  , peeled: peeling.peeled
  , steps: visited.steps + peeling.steps
  }
  where
  visited = visit (childrenOf words) { seen: Set.empty, steps: 0 }
    [ rootHead ]
  missed = Array.filter (not <<< reachedBy visited) words
  peeling = peeled missed

reachedBy ∷ Visited → Headed → Boolean
reachedBy visited word = Set.member (wordHead word.id) visited.seen

-- | Each head's dependents, as the heads they are to their own.
childrenOf ∷ Array Headed → Map Head (Array Head)
childrenOf words = Map.fromFoldableWith (<>) (map childPair words)
  where
  childPair word = Tuple word.head [ wordHead word.id ]

-- | The heads seen, with the layer reached last and everything below it,
-- | one layer of dependents a step; each is followed once.
visit ∷ Map Head (Array Head) → Visited → Array Head → Visited
visit children visited layer =
  if Array.null layer then visited
  else visit children withLayer (Array.filter unseen below)
  where
  below = Array.concatMap dependentsOf layer
  withLayer =
    { seen: Set.union visited.seen (Set.fromFoldable layer)
    , steps: visited.steps + Array.length below
    }
  dependentsOf id = fromMaybe [] (Map.lookup id children)
  unseen id = not (Set.member id withLayer.seen)

-- | The words given peeled from those no other of them depends on, until
-- | only the words on a cycle are left.
peeled ∷ Array Headed → Peeling
peeled missed = peel (headsOf missed) start (Array.filter leaf selves)
  where
  selves = map (wordHead <<< _.id) missed
  counts = dependentCounts missed
  start = { peeled: Set.empty, counts, steps: 0 }
  leaf self = not (Map.member self counts)

-- | Each word's HEAD, by the head it is to its dependents.
headsOf ∷ Array Headed → Map Head Head
headsOf words = Map.fromFoldable (map headPair words)
  where
  headPair word = Tuple (wordHead word.id) word.head

-- | How many of the words depend on each head.
dependentCounts ∷ Array Headed → Map Head Int
dependentCounts words = Map.fromFoldableWith (+) (map counted words)
  where
  counted word = Tuple word.head 1

-- | The layer peeled, and then each word left with no dependent once it
-- | is: one head followed for each word peeled.
peel ∷ Map Head Head → Peeling → Array Head → Peeling
peel heads peeling layer =
  if Array.null layer then peeling
  else peel heads next freedLayer
  where
  freedLayer = Array.nub (Array.filter freed parents)
  parents = Array.mapMaybe headOf layer
  headOf self = Map.lookup self heads
  next =
    { peeled: Set.union peeling.peeled (Set.fromFoldable layer)
    , counts: foldl lessOne peeling.counts parents
    , steps: peeling.steps + Array.length parents
    }
  freed parent = Map.lookup parent next.counts == Just 0

-- | The counts with one dependent fewer for the head.
lessOne ∷ Map Head Int → Head → Map Head Int
lessOne counts parent = Map.insert parent (remaining - 1) counts
  where
  remaining = fromMaybe 0 (Map.lookup parent counts)
