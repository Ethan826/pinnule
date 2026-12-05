-- | The nodes the root reaches, as a tree (P2-T06 ruling 3): grown
-- | breadth first from the root, each node a child of the first node to
-- | reach it, so even a hand-built sentence whose heads cycle gives a
-- | tree. It records each node's children in sentence order and the
-- | first word of each placed node's subtree, found from the deepest
-- | node up. Both loops are tail calls or folds, so a chain of any
-- | length is grown in constant stack; the mapping recurses only as deep
-- | as a JSON v2 document nests (`Features.FromDependencies.Levels`).
module Features.FromDependencies.Tree
  ( Tree
  , spanningTree
  , childrenOf
  , firstOf
  , isPlaced
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldl, minimum)
import Data.Map (Map)
import Data.Map as Map
import Data.Maybe (fromMaybe)
import Data.Set (Set)
import Data.Set as Set
import Data.Tuple (Tuple(..))
import Domain.Dependencies (Head, WordId, wordHead)
import Features.FromDependencies.Nodes (Node)

-- | Each placed node's children, the IDs placed, and the first word of
-- | each placed node's subtree, by its ID.
type Tree =
  { children ∷ Map WordId (Array Node)
  , placed ∷ Set WordId
  , firsts ∷ Map WordId WordId
  }

-- | The tree being grown: its children, and the depth below the root of
-- | each node placed so far, by its ID.
type Growing =
  { children ∷ Map WordId (Array Node), depths ∷ Map WordId Int }

-- | The tree the root reaches through the nodes' heads.
spanningTree ∷ Array Node → Node → Tree
spanningTree nodes root = withFirsts root grown
  where
  grown = grow (dependentsByHead nodes) start 0 [ root ]
  start = { children: Map.empty, depths: Map.singleton root.id 0 }

-- | The node's children in sentence order.
childrenOf
  ∷ ∀ r. { children ∷ Map WordId (Array Node) | r } → Node → Array Node
childrenOf tree node = fromMaybe [] (Map.lookup node.id tree.children)

-- | The ID of the first word of the node's subtree in sentence order.
firstOf ∷ Tree → Node → WordId
firstOf tree node = fromMaybe node.id (Map.lookup node.id tree.firsts)

-- | Whether the root reaches the node.
isPlaced ∷ Tree → Node → Boolean
isPlaced tree node = Set.member node.id tree.placed

-- | The tree grown by one layer a step, from the layer at the depth.
grow ∷ Map Head (Array Node) → Growing → Int → Array Node → Growing
grow byHead tree depth layer =
  if Array.null layer then tree
  else grow byHead grown deeper next
  where
  deeper = depth + 1
  grown = foldl (adopt byHead deeper) tree layer
  next = Array.concatMap (childrenOf grown) layer

-- | The parent's dependents not yet placed become its children, at the
-- | depth below it.
adopt ∷ Map Head (Array Node) → Int → Growing → Node → Growing
adopt byHead depth tree parent =
  { children: Map.insert parent.id kids tree.children
  , depths: Map.union tree.depths (Map.fromFoldable (map atDepth kids))
  }
  where
  dependents = fromMaybe [] (Map.lookup (wordHead parent.id) byHead)
  unplaced node = not (Map.member node.id tree.depths)
  kids = Array.nubBy (comparing _.id) (Array.filter unplaced dependents)
  atDepth node = Tuple node.id depth

-- | The grown tree with each subtree's first word, found deepest node
-- | first, so that each node's children are met before it.
withFirsts ∷ Node → Growing → Tree
withFirsts root grown =
  { children: grown.children
  , placed: Map.keys grown.depths
  , firsts: foldl firstWith Map.empty deepestFirst
  }
  where
  placedNodes = Array.cons root
    (Array.concat (Array.fromFoldable grown.children))
  deepestFirst = Array.sortWith (negate <<< depthOf) placedNodes
  depthOf node = fromMaybe 0 (Map.lookup node.id grown.depths)
  firstWith firsts node = Map.insert node.id (firstBelow firsts node) firsts
  firstBelow firsts node = fromMaybe node.id
    ( minimum
        (Array.cons node.id (map (firstIn firsts) (childrenOf grown node)))
    )
  firstIn firsts child = fromMaybe child.id (Map.lookup child.id firsts)

-- | Each head's dependents, in sentence order.
dependentsByHead ∷ Array Node → Map Head (Array Node)
dependentsByHead nodes = map (Array.sortWith _.id)
  (Map.fromFoldableWith (<>) (map keyed nodes))
  where
  keyed node = Tuple node.head [ node ]
