-- | The grammatical analysis of a sentence, as a person or a language model
-- | writes it. Fields name the grammatical function; what fills a slot
-- | states its own category (`Domain.Grammar.Head`,
-- | `Domain.Grammar.Modifier`). Every word is written as it appears in the
-- | sentence, once per occurrence; `Features.Validate` checks that.
-- |
-- | This is version 2 of the tree (Phase 2 design, "The grammar AST"): a
-- | subject, a predicate of one or more parts, each a verb of one or more
-- | words with its adverbs and phrases and an optional direct object, and
-- | the modifiers and phrases of every noun, nested (P2-T02, P2-T03). A
-- | subject, an object and a phrase's object are nominals, which may be
-- | coordinated, as a predicate's parts may (P2-T04). A noun phrase and a
-- | nominal are defined with the modifiers (`Domain.Grammar.Modifier`),
-- | since a phrase's object is one, and re-exported here.
module Domain.Grammar
  ( Analysis
  , Sentence(..)
  , Clause
  , Predicate
  , PredicatePart
  , Verb
  , mkPredicate
  , simplePredicate
  , predicateParts
  , predicateSharedObject
  , predicateShared
  , predicateWords
  , module Exports
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.FoldableWithIndex (foldMapWithIndex)
import Data.Maybe (Maybe(..), isJust, maybe)
import Data.Variant (Variant)
import Domain.Grammar.Coordination
  ( Compound(..)
  , CompoundErrors
  , CompoundFailure(..)
  , compoundItems
  , compoundWords
  , refusedCompound
  )
import Domain.Grammar.Modifier (Nominal)
import Domain.Grammar.NounWords (nominalWords)
import Domain.Grammar.Modifier (Nominal, NounPhrase) as Exports
import Domain.Grammar.VerbModifier (VerbModifier, verbModifierWords)

-- | The sentence as written, and one or more analyses of it. Each
-- | alternative is checked and drawn on its own.
-- |
-- | - `sentence`: the sentence as written, punctuation and all: "Love
-- |   conquers." Each alternative is drawn on its own baseline (notation
-- |   reference, section 2.1).
-- | - `alternatives`: the analyses of the sentence, more than one only
-- |   where it is genuinely ambiguous: in "French teachers protest.",
-- |   "French" as an adjective or as a noun. Each is drawn as its own
-- |   diagram (notation reference, section 2.1).
type Analysis =
  { sentence ∷ String
  , alternatives ∷ NonEmptyArray Sentence
  }

-- | One analysis of a sentence. In this slice a sentence is one simple
-- | clause; later constructs add constructors.
data Sentence
  -- | A simple sentence: one clause, as "Love conquers." It has a subject
  -- | and a predicate, and is drawn on one baseline (notation reference,
  -- | section 2.1).
  = SimpleSentence Clause

derive instance Eq Sentence

instance Show Sentence where
  show (SimpleSentence clause) = "(SimpleSentence " <> show clause <> ")"

-- | A clause: a subject and what is said about it.
-- |
-- | - `subject`: who or what the clause is about: "Love" in "Love
-- |   conquers." It stands left of the subject–predicate divider
-- |   (notation reference, section 2.2); a compound subject, "James and
-- |   John", closes as a fork into the divider (section 2.13).
-- | - `predicate`: what the clause says about the subject: "conquers" in
-- |   "Love conquers." It stands right of the subject–predicate divider
-- |   (notation reference, section 2.2).
type Clause =
  { subject ∷ Nominal
  , predicate ∷ Predicate
  }

-- | What the clause says about its subject. Built by `mkPredicate`, or
-- | `simplePredicate` for one part.
-- |
-- | - `parts`: one verb with its object, or a coordination of several:
-- |   "study and recite" in "James and John study and recite grammar and
-- |   arithmetic." A coordination opens as a fork after the divider
-- |   (notation reference, section 2.13).
-- | - `sharedObject`: the object of every part, if the parts share one:
-- |   "grammar and arithmetic" in the same sentence. The fork closes again
-- |   before it, behind the direct-object divider (section 2.13). Only a
-- |   coordination of parts with no object of their own has one.
-- | - `shared`: the modifiers of every part: "On Sundays" in "On Sundays
-- |   the villagers rested and prayed." Each hangs from the merged
-- |   segment between the divider and the fork (section 2.13). Only a
-- |   coordination has them.
newtype Predicate = Predicate
  { parts ∷ Compound PredicatePart
  , sharedObject ∷ Maybe Nominal
  , shared ∷ Array VerbModifier
  }

derive instance Eq Predicate

instance Show Predicate where
  show (Predicate predicate) = "(Predicate " <> show predicate <> ")"

-- | A verb and, if there is one, its direct object.
-- |
-- | - `verb`: the verb with its own modifiers: "fall quietly" in "The
-- |   leaves fall quietly." It is written on the baseline right of the
-- |   subject–predicate divider (notation reference, section 2.2), or on
-- |   its own line of a fork.
-- | - `directObject`: what receives the action, if there is one:
-- |   "writing" in "Clear thinking makes clear writing." It stands behind
-- |   the direct-object divider (notation reference, section 2.3).
type PredicatePart =
  { verb ∷ Verb
  , directObject ∷ Maybe Nominal
  }

-- | The verb's words in the order the author gives them, which is the
-- | order they are drawn in, and the words that modify the verb.
-- |
-- | - `words`: the verb, one word or several: "is falling" in "The cold
-- |   November rain is falling." The words are written together on the
-- |   baseline (notation reference, section 2.2).
-- | - `modifiers`: the modifiers of the verb, adverbs and prepositional
-- |   phrases: "quietly" in "The leaves fall quietly." Each hangs on a
-- |   slant under the verb (notation reference, sections 2.6 and 2.8).
type Verb =
  { words ∷ NonEmptyArray String
  , modifiers ∷ Array VerbModifier
  }

-- | The predicate, or every failure (P2-T04 ruling 2): a shared object or
-- | shared modifiers on a single part, and a shared object beside any
-- | part's own object, each at its path.
mkPredicate
  ∷ ∀ r
  . { parts ∷ Compound PredicatePart
    , sharedObject ∷ Maybe Nominal
    , shared ∷ Array VerbModifier
    }
  → Either (Variant (CompoundErrors r)) Predicate
mkPredicate predicate =
  refusedCompound (Predicate predicate) (predicateFailures predicate)

-- | One part, with nothing shared.
simplePredicate ∷ PredicatePart → Predicate
simplePredicate part =
  Predicate { parts: Single part, sharedObject: Nothing, shared: [] }

predicateParts ∷ Predicate → Compound PredicatePart
predicateParts (Predicate predicate) = predicate.parts

predicateSharedObject ∷ Predicate → Maybe Nominal
predicateSharedObject (Predicate predicate) = predicate.sharedObject

predicateShared ∷ Predicate → Array VerbModifier
predicateShared (Predicate predicate) = predicate.shared

-- | The parts' written words with their joiners, then the shared object's
-- | and the shared modifiers', in tree order.
predicateWords ∷ Predicate → Array String
predicateWords (Predicate predicate) =
  compoundWords partWords predicate.parts
    <> maybe [] nominalWords predicate.sharedObject
    <> (verbModifierWords =<< predicate.shared)

-- | The verb's words, its modifiers' and its object's.
partWords ∷ PredicatePart → Array String
partWords part = NonEmptyArray.toArray part.verb.words
  <> (verbModifierWords =<< part.verb.modifiers)
  <> maybe [] nominalWords part.directObject

-- | What a predicate may not hold.
predicateFailures
  ∷ { parts ∷ Compound PredicatePart
    , sharedObject ∷ Maybe Nominal
    , shared ∷ Array VerbModifier
    }
  → Array CompoundFailure
predicateFailures predicate = case predicate.parts of
  Single _ → singleFailures predicate.sharedObject predicate.shared
  Coordinated _ → besideOwn
  where
  parts = NonEmptyArray.toArray (compoundItems predicate.parts)
  besideOwn
    | isJust predicate.sharedObject = foldMapWithIndex ownObjectAt parts
    | otherwise = []

-- | A single part's shared object and shared modifiers, each refused.
singleFailures
  ∷ Maybe Nominal → Array VerbModifier → Array CompoundFailure
singleFailures sharedObject shared =
  (if isJust sharedObject then [ SharedObjectOnSingle ] else [])
    <> (if Array.null shared then [] else [ SharedOnSingle ])

-- | The part refused if it has an object of its own beside a shared one.
ownObjectAt ∷ Int → PredicatePart → Array CompoundFailure
ownObjectAt index part
  | isJust part.directObject = [ SharedObjectBesideOwn index ]
  | otherwise = []
