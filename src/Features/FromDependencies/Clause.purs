-- | The clause (P2-T06 ruling 3): the root is a `VERB` with the relation
-- | `root` and exactly one `nsubj` or `nsubj:pass`, the subject. The verb's
-- | words are it and its `aux` and `aux:pass` children in sentence order
-- | ("was beheaded"); an `obj` child is the direct object, at most one;
-- | `advmod` and `compound:prt` children are adverbs, and `obl` and
-- | `obl:agent` children prepositional phrases, in the sentence order of
-- | each one's first word. Any other root, a copula clause's among them,
-- | and any other child are refused.
module Features.FromDependencies.Clause (clauseOf) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse, traverse_)
import Domain.Grammar (Clause, simplePredicate)
import Domain.Grammar.Modifier (Nominal, singleNominal)
import Domain.Grammar.VerbModifier (VerbModifier(..))
import Features.FromDependencies.Adverbs (adverbOf)
import Features.FromDependencies.Mapped (Mapped, checked, refused)
import Features.FromDependencies.NounPhrases (nounPhraseOf, phraseOf)
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Refusal (Refusal, RefusalKind(..))
import Features.FromDependencies.Relations
  ( auxiliaries
  , object
  , obliques
  , rootRelation
  , subjects
  , verb
  , verbAdverbs
  )
import Features.FromDependencies.Rules
  ( childless
  , firstOnly
  , hasRelation
  , inSentenceOrder
  , othersRefused
  , refusalAt
  , relationIn
  , unread
  , unreadEach
  )
import Features.FromDependencies.Tree (Tree, childrenOf)

-- | The root's children by their part in the clause.
type Parts =
  { subjects ∷ Array Node
  , auxiliaries ∷ Array Node
  , objects ∷ Array Node
  , modifiers ∷ Array Node
  , others ∷ Array Node
  }

-- | The level of a subject's, an object's and a verb's modifiers.
topLevel ∷ Int
topLevel = 0

clauseOf ∷ Tree → Node → Mapped Clause
clauseOf tree root = ado
  _ ← checked (rootRefusals root)
  subject ← subjectOf tree root parts.subjects
  _ ← traverse_ (childless tree) parts.auxiliaries
  directObject ← objectOf tree parts.objects
  modifiers ← traverse (verbModifierOf tree)
    (inSentenceOrder tree parts.modifiers)
  _ ← unreadEach parts.others
  in
    { subject
    , predicate: simplePredicate
        { verb: { words: wordsOf root parts.auxiliaries, modifiers }
        , directObject
        }
    }
  where
  parts = partsOf (childrenOf tree root)

partsOf ∷ Array Node → Parts
partsOf children =
  { subjects: Array.filter (relationIn subjects) children
  , auxiliaries: Array.filter (relationIn auxiliaries) children
  , objects: Array.filter (hasRelation object) children
  , modifiers: Array.filter (relationIn (verbAdverbs <> obliques)) children
  , others: Array.filter other children
  }
  where
  read = subjects <> auxiliaries <> [ object ] <> verbAdverbs <> obliques
  other child = not (relationIn read child)

-- | A root that is not a verb, or whose relation is not `root`.
rootRefusals ∷ Node → Array Refusal
rootRefusals root
  | root.upos /= verb = [ notVerb root ]
  | root.relation /= rootRelation = [ unread root ]
  | otherwise = []

notVerb ∷ Node → Refusal
notVerb root = refusalAt UnsupportedRelation root
  ( show root.label <> " is the root but not a verb; a clause with a "
      <> "complement is read in Phase 3"
  )

-- | The one subject; none is refused at the root, a second at itself.
subjectOf ∷ Tree → Node → Array Node → Mapped Nominal
subjectOf tree root found = case Array.uncons found of
  Nothing → refused (noSubject root)
  Just { head, tail } → othersRefused tail (nominalOf tree head)

noSubject ∷ Node → Refusal
noSubject root =
  refusalAt UnsupportedRelation root (show root.label <> " has no subject")

-- | The direct object, if any; a second is refused.
objectOf ∷ Tree → Array Node → Mapped (Maybe Nominal)
objectOf tree found = firstOnly (nominalOf tree) found

-- | A subject's or an object's nominal, its modifiers at the top level.
nominalOf ∷ Tree → Node → Mapped Nominal
nominalOf tree node =
  map singleNominal (nounPhraseOf tree topLevel node (childrenOf tree node))

-- | A verb's modifier, at the top level.
verbModifierOf ∷ Tree → Node → Mapped VerbModifier
verbModifierOf tree child
  | relationIn verbAdverbs child = map Adverb (adverbOf tree topLevel child)
  | otherwise = map Prepositional (phraseOf tree topLevel child)

-- | The verb's words in sentence order: the root and its auxiliaries.
wordsOf ∷ Node → Array Node → NonEmptyArray.NonEmptyArray String
wordsOf root auxiliaryNodes = map _.label
  (NonEmptyArray.sortWith _.id (NonEmptyArray.cons' root auxiliaryNodes))
