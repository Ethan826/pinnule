-- | A noun phrase's appositive (P2-T06 ruling 3, P2-T06b ruling 1): its
-- | `appos` child, one at most, a head with its modifiers; an appositive
-- | of the appositive is refused, as P2-T05 draws none. An `appos` child
-- | with `conj` children is a compound appositive (P2-T05b), whose
-- | conjuncts may share dependents, on a noun phrase that is not itself
-- | a conjunct; on a conjunct it is refused at its word, as P2-T05b
-- | ruling 5 draws none. The noun's modifiers are read by the reader
-- | given, so this module stands apart from the noun phrases', which call
-- | it; an appositive's modifiers stand at its level, one below its
-- | host's. An appositive below the deepest level is left to read with
-- | its host's kind, so a compound one on a conjunct is refused there too
-- | (P2-T06b review 2 F1).
module Features.FromDependencies.Appositives
  ( ModifierReader
  , appositiveOf
  , appositiveHeadedBy
  , appositivePhraseOf
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), maybe')
import Data.Traversable (traverse)
import Domain.Grammar.Modifier
  ( Appositive(..)
  , AppositivePhrase
  , NounModifier
  )
import Features.FromDependencies.Coordinations
  ( Conjunct
  , Coordination
  , coordinationOf
  , laterConjuncts
  , nominalKind
  , uncorrelated
  )
import Features.FromDependencies.Heads (headedBy)
import Features.FromDependencies.Levels (beyond, isBeyond)
import Features.FromDependencies.Mapped (Mapped, refusedPending)
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Refusal (RefusalKind(..))
import Features.FromDependencies.Relations (apposition)
import Features.FromDependencies.Role (Host(..), Role(..))
import Features.FromDependencies.Rules
  ( hasRelation
  , inSentenceOrder
  , othersRefused
  , refusalAt
  , unreadEach
  )
import Features.FromDependencies.Tree (Tree, childrenOf)

-- | How a noun's modifier is read at a level.
type ModifierReader = Tree → Int → Node → Mapped NounModifier

-- | The appositive at the level, from the `appos` children given: the
-- | first, any other refused.
appositiveOf
  ∷ ModifierReader → Tree → Int → Host → Array Node → Mapped (Maybe Appositive)
appositiveOf modifier tree level host appositives =
  case Array.uncons appositives of
    Nothing → pure Nothing
    Just { head, tail } →
      othersRefused tail (appositiveHeadedBy modifier tree level host head)

-- | The appositive the node heads, at the level.
appositiveHeadedBy
  ∷ ModifierReader → Tree → Int → Host → Node → Mapped (Maybe Appositive)
appositiveHeadedBy modifier tree level host node
  | isBeyond level = beyond (AppositiveRole host) node
  | otherwise = appositiveWithin modifier tree level host node

-- | A head and its modifiers at the level, from the children given.
appositivePhraseOf
  ∷ ModifierReader → Tree → Int → Node → Array Node → Mapped AppositivePhrase
appositivePhraseOf modifier tree level node children = ado
  head ← headed.head
  modifiers ← traverse (modifier tree level)
    (inSentenceOrder tree headed.rest)
  in { head, modifiers }
  where
  headed = headedBy tree node children

-- | The appositive the node heads, at a level within the deepest, only the
-- | branch selected read (P2-T06b review 3 F2): simple,
-- | or compound on a host that stands alone.
appositiveWithin
  ∷ ModifierReader → Tree → Int → Host → Node → Mapped (Maybe Appositive)
appositiveWithin modifier tree level host node =
  maybe' simple compound split.later
  where
  split = laterConjuncts (childrenOf tree node)
  simple _ = map (Just <<< SimpleAppositive)
    (appositiveConjunct modifier tree level { node, children: split.rest })
  compound later = case host of
    ConjunctHost → onConjunct node
    SingleHost → compoundAt later
  compoundAt later = compoundAppositive modifier tree level
    (coordinationOf tree (nominalKind tree) node split.rest later)

-- | A compound appositive: its conjuncts, joined, and what they share.
compoundAppositive
  ∷ ModifierReader → Tree → Int → Coordination → Mapped (Maybe Appositive)
compoundAppositive modifier tree level coordination = ado
  coordinated ← uncorrelated (appositiveConjunct modifier tree level)
    coordination
  shared ← traverse (modifier tree level)
    (inSentenceOrder tree coordination.shared)
  in
    Just
      ( CompoundAppositive
          { first: coordinated.first, rest: coordinated.rest, shared }
      )

-- | One noun phrase of an appositive; an appositive of its own refused.
appositiveConjunct
  ∷ ModifierReader → Tree → Int → Conjunct → Mapped AppositivePhrase
appositiveConjunct modifier tree level conjunct = ado
  phrase ← appositivePhraseOf modifier tree level conjunct.node sorted.no
  _ ← unreadEach sorted.yes
  in phrase
  where
  sorted = Array.partition (hasRelation apposition) conjunct.children

-- | A compound appositive on a conjunct, refused at its word and left to
-- | read below as an appositive on a host that stands alone, so its
-- | conjuncts are read.
onConjunct ∷ ∀ a. Node → Mapped a
onConjunct node = refusedPending
  ( refusalAt UnsupportedRelation node
      ( show node.label <> " is a compound appositive on a conjunct, "
          <> "which Phase 2 does not draw"
      )
  )
  [ { role: AppositiveRole SingleHost, node } ]
