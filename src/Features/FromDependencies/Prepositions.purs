-- | A prepositional phrase's parts in the parse (P2-T06 ruling 3): its
-- | preposition is the one `case` child of the noun it heads, an
-- | `advmod` of that noun standing before the preposition modifies the
-- | whole phrase ("only in the atmosphere"; "just below the Falls", since
-- | UD does not mark the difference), and the noun's other children are
-- | its object's. No preposition, or a second, is refused.
module Features.FromDependencies.Prepositions
  ( PhraseParts
  , phraseParts
  , prepositionOf
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (minimum)
import Data.Maybe (Maybe(..), maybe)
import Features.FromDependencies.Mapped (Mapped, refused)
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Refusal (Refusal, RefusalKind(..))
import Features.FromDependencies.Relations (adverbModifier, caseMarker)
import Features.FromDependencies.Rules
  ( alone
  , hasRelation
  , othersRefused
  , refusalAt
  )
import Features.FromDependencies.Tree (Tree)

-- | A phrase's object and what stands around it: its `case` children,
-- | the adverbs before the first of them, and the object's other
-- | children.
type PhraseParts =
  { cases ∷ Array Node, adverbs ∷ Array Node, rest ∷ Array Node }

phraseParts ∷ Array Node → PhraseParts
phraseParts children =
  { cases: sorted.yes
  , adverbs: Array.filter beforeCase others.yes
  , rest: others.no <> Array.filter (not <<< beforeCase) others.yes
  }
  where
  sorted = Array.partition (hasRelation caseMarker) children
  others = Array.partition (hasRelation adverbModifier) sorted.no
  firstCase = minimum (map _.id sorted.yes)
  beforeCase adverb = maybe false (adverb.id < _) firstCase

-- | The phrase's one preposition; none, or a second, is refused.
prepositionOf ∷ Tree → Node → Array Node → Mapped String
prepositionOf tree node cases = case Array.uncons cases of
  Nothing → refused (noPreposition node)
  Just { head, tail } → othersRefused tail (labelAlone tree head)

-- | The node's label; it takes no children.
labelAlone ∷ Tree → Node → Mapped String
labelAlone tree node = alone tree node (pure node.label)

noPreposition ∷ Node → Refusal
noPreposition node = refusalAt UnsupportedRelation node
  ( show node.label <> " has the relation " <> node.relation
      <> " with no preposition, which Phase 2 does not read"
  )
