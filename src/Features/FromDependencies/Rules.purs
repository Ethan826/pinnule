-- | What every rule of the mapping shares (P2-T06 ruling 3): sorting a
-- | node's children by relation, refusing a child no rule reads (and
-- | leaving what lies below it to read in the part its relation gives
-- | it), and ordering modifiers by the first word of each in the
-- | sentence.
module Features.FromDependencies.Rules
  ( hasRelation
  , relationIn
  , unread
  , unreadNode
  , unreadEach
  , childless
  , othersRefused
  , alone
  , firstOnly
  , inSentenceOrder
  , refusalAt
  , hasCase
  , without
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (traverse_)
import Data.Maybe (Maybe(..))
import Features.FromDependencies.Mapped (Mapped, refusedPending)
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Refusal
  ( Culprit(..)
  , Refusal
  , RefusalKind(..)
  )
import Features.FromDependencies.Relations (caseMarker)
import Features.FromDependencies.Role (roleOf)
import Features.FromDependencies.Tree (Tree, childrenOf, firstOf)

hasRelation ∷ String → Node → Boolean
hasRelation relation node = node.relation == relation

relationIn ∷ Array String → Node → Boolean
relationIn relations node = Array.elem node.relation relations

-- | A node no rule reads where it stands, refused with its relation.
unread ∷ Node → Refusal
unread node = refusalAt UnsupportedRelation node
  ( show node.label <> " has the relation " <> node.relation
      <> " where Phase 2 does not read it"
  )

-- | The node refused as unread, left to read below in the part its
-- | relation gives it (P2-T06 review F9).
unreadNode ∷ ∀ a. Node → Mapped a
unreadNode node = refusedPending (unread node)
  [ { role: roleOf node, node } ]

-- | Each node refused as unread.
unreadEach ∷ Array Node → Mapped Unit
unreadEach nodes = traverse_ unreadNode nodes

-- | Each child of a node that takes none, refused as unread.
childless ∷ Tree → Node → Mapped Unit
childless tree node = unreadEach (childrenOf tree node)

-- | The value, with each of the other nodes refused as unread.
othersRefused ∷ ∀ a. Array Node → Mapped a → Mapped a
othersRefused others value = value <* unreadEach others

-- | The value, with the node's children refused: it takes none.
alone ∷ ∀ a. Tree → Node → Mapped a → Mapped a
alone tree node value = value <* childless tree node

-- | The first node read by the rule, each later one refused; nothing
-- | for no node.
firstOnly ∷ ∀ a. (Node → Mapped a) → Array Node → Mapped (Maybe a)
firstOnly read nodes = case Array.uncons nodes of
  Nothing → pure Nothing
  Just { head, tail } → othersRefused tail (readJust read head)

-- | The nodes in the sentence order of each one's first word.
inSentenceOrder ∷ Tree → Array Node → Array Node
inSentenceOrder tree nodes = Array.sortWith (firstOf tree) nodes

refusalAt ∷ RefusalKind → Node → String → Refusal
refusalAt kind node says = { kind, culprit: WordAt node.id, says }

-- | Whether the node has a `case` child, a preposition.
hasCase ∷ Tree → Node → Boolean
hasCase tree node = Array.any (hasRelation caseMarker) (childrenOf tree node)

-- | The nodes but those given, compared by ID.
without ∷ Array Node → Array Node → Array Node
without removed nodes = Array.filter kept nodes
  where
  kept node = not (Array.any (sameId node) removed)
  sameId node other = node.id == other.id

readJust ∷ ∀ a. (Node → Mapped a) → Node → Mapped (Maybe a)
readJust read node = map Just (read node)
