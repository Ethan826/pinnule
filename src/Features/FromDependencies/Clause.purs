-- | The clause (P2-T06 ruling 3, P2-T06b ruling 1): the root is a `VERB`
-- | with the relation `root` and exactly one `nsubj` or `nsubj:pass`, the
-- | subject. A root with `conj` children opens a compound predicate, each
-- | part a verb, whose dependents may be shared
-- | (`Features.FromDependencies.Coordinations`): a shared `obj` is the
-- | shared object, unless another part has an object of its own, and a
-- | shared adverb or phrase is a shared modifier. Each part's words are
-- | its verb and its `aux` and `aux:pass` children in sentence order ("was
-- | beheaded"); an `obj` child is its direct object, at most one;
-- | `advmod` and `compound:prt` children are adverbs, and `obl` and
-- | `obl:agent` children prepositional phrases, each perhaps
-- | coordinated, in the sentence order of each one's first word. Any
-- | other root, a copula clause's among them, and any other child are
-- | refused.
module Features.FromDependencies.Clause (clauseOf) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), maybe')
import Data.Traversable (traverse, traverse_)
import Domain.Grammar
  ( Clause
  , Predicate
  , PredicatePart
  , mkPredicate
  , simplePredicate
  )
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Modifier (Nominal)
import Domain.Grammar.VerbModifier (VerbModifier, VerbModifierOf(..))
import Features.FromDependencies.Coordinations
  ( Conjunct
  , Coordination
  , Kind
  , coordinatedWith
  , coordinationOf
  , laterConjuncts
  )
import Features.FromDependencies.Drawable (drawable, noReading)
import Features.FromDependencies.Mapped (Mapped, checked, refused, settledBy)
import Features.FromDependencies.ModifierCoordinations (itemsAs, verbAdverbOf)
import Features.FromDependencies.NounPhrases
  ( Phrases(..)
  , nominalOf
  , phrasesOf
  )
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Refusal (Refusal, RefusalKind(..))
import Features.FromDependencies.Role (AdverbOf(..), Role(..))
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

-- | A verb's children by their part in its predicate.
type Parts =
  { auxiliaries ∷ Array Node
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
  subject ← subjectOf tree root sorted.yes
  predicate ← predicateOf tree root sorted.no
  in { subject, predicate }
  where
  sorted = Array.partition (relationIn subjects) (childrenOf tree root)

-- | The root's predicate, from its children but the subjects: one part,
-- | or a compound.
predicateOf ∷ Tree → Node → Array Node → Mapped Predicate
predicateOf tree root children = maybe' single compound split.later
  where
  split = laterConjuncts children
  single _ =
    map simplePredicate (partOf tree { node: root, children: split.rest })
  compound later = compoundPredicate tree
    (coordinationOf tree (predicateKind tree root later) root split.rest later)

-- | A coordination of verbs: each later conjunct is one, and an object
-- | may be shared only where no other part has one of its own.
predicateKind ∷ Tree → Node → NonEmptyArray Node → Kind
predicateKind tree root later =
  { fits: isVerb, slot: Just { takes: mayShare, roleIn: predicateRole } }
  where
  isVerb node = node.upos == verb
  verbs = Array.cons root (NonEmptyArray.toArray later)
  hasObject node = Array.any (hasRelation object) (childrenOf tree node)
  mayShare owner child = not (hasRelation object child)
    || not (Array.any (otherWithObject owner) verbs)
  otherWithObject owner node = node.id /= owner.id && hasObject node

-- | The part a predicate reads its dependent in, shared or a part's own
-- | alike: an object, an adverb, a phrase, or a word it cannot take.
predicateRole ∷ Node → Role
predicateRole child
  | hasRelation object child = NominalRole
  | relationIn verbAdverbs child = AdverbRole OfVerb
  | relationIn obliques child = PhraseRole
  | otherwise = UnreadRole

-- | A compound predicate: its parts, joined, its shared object and its
-- | shared modifiers; any other shared dependent refused. A shared object
-- | beside a part's own is `no-reading` whatever its parts' modifiers
-- | give, so a refusal below them cannot hide it (P2-T06b review 2 F2).
compoundPredicate ∷ Tree → Coordination → Mapped Predicate
compoundPredicate tree coordination = settledBy (drawable mkPredicate) ado
  _ ← checked (objectClashes coordination sorted.objects)
  coordinated ← coordinatedWith (partOf tree) coordination
  sharedObject ← firstOnly (nominalAt tree) sorted.objects
  shared ← traverse (verbModifierOf tree)
    (inSentenceOrder tree sorted.modifiers)
  _ ← unreadEach sorted.others
  in { parts: Coordinated coordinated, sharedObject, shared }
  where
  sorted = partsOf coordination.shared

-- | `no-reading` if an object is shared while a part has its own.
objectClashes ∷ Coordination → Array Node → Array Refusal
objectClashes coordination sharedObjects
  | Array.null sharedObjects = []
  | Array.any hasOwnObject (conjunctsOf coordination) = [ noReading ]
  | otherwise = []

-- | The coordination's conjuncts, the first first.
conjunctsOf ∷ Coordination → Array Conjunct
conjunctsOf coordination = Array.cons coordination.first
  (map _.conjunct (NonEmptyArray.toArray coordination.rest))

-- | Whether the conjunct has an object of its own.
hasOwnObject ∷ Conjunct → Boolean
hasOwnObject conjunct = Array.any (hasRelation object) conjunct.children

-- | A verb, its auxiliaries, its object and its modifiers.
partOf ∷ Tree → Conjunct → Mapped PredicatePart
partOf tree conjunct = ado
  _ ← traverse_ (childless tree) parts.auxiliaries
  directObject ← firstOnly (nominalAt tree) parts.objects
  modifiers ← traverse (verbModifierOf tree)
    (inSentenceOrder tree parts.modifiers)
  _ ← unreadEach parts.others
  in
    { verb: { words: wordsOf conjunct.node parts.auxiliaries, modifiers }
    , directObject
    }
  where
  parts = partsOf conjunct.children

partsOf ∷ Array Node → Parts
partsOf children =
  { auxiliaries: Array.filter (relationIn auxiliaries) children
  , objects: Array.filter (hasRelation object) children
  , modifiers: Array.filter (relationIn (verbAdverbs <> obliques)) children
  , others: Array.filter other children
  }
  where
  read = auxiliaries <> [ object ] <> verbAdverbs <> obliques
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
  Just { head, tail } → othersRefused tail (nominalAt tree head)

noSubject ∷ Node → Refusal
noSubject root =
  refusalAt UnsupportedRelation root (show root.label <> " has no subject")

-- | A subject's or an object's nominal, its modifiers at the top level.
nominalAt ∷ Tree → Node → Mapped Nominal
nominalAt tree node = nominalOf tree topLevel node (childrenOf tree node)

-- | A verb's modifier, at the top level, perhaps coordinated.
verbModifierOf ∷ Tree → Node → Mapped VerbModifier
verbModifierOf tree child
  | relationIn verbAdverbs child = verbAdverbOf tree topLevel child
  | otherwise = map phrasesModifier (phrasesOf tree topLevel child)

-- | The phrases as one verb modifier.
phrasesModifier ∷ Phrases → VerbModifier
phrasesModifier phrases = case phrases of
  OnePhrase phrase → Prepositional phrase
  Phrases coordinated → Coordinate (itemsAs Prepositional coordinated)

-- | The verb's words in sentence order: it and its auxiliaries.
wordsOf ∷ Node → Array Node → NonEmptyArray String
wordsOf node auxiliaryNodes = map _.label
  (NonEmptyArray.sortWith _.id (NonEmptyArray.cons' node auxiliaryNodes))
