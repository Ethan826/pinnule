-- | The grammatical analysis of a sentence, as a person or a language model
-- | writes it. Fields name the grammatical function; what fills a slot
-- | states its own category (`Domain.Grammar.Head`,
-- | `Domain.Grammar.Modifier`). Every word is written as it appears in the
-- | sentence, once per occurrence; `Features.Validate` checks that.
-- |
-- | This is version 2 of the tree (Phase 2 design, "The grammar AST"): a
-- | subject, a predicate of one or more parts, each a verb of one or more
-- | words with its adverbs and phrases, an optional direct object and an
-- | optional complement (P3-T01, `Domain.Grammar.Complement`), and the
-- | modifiers and phrases of every noun, nested (P2-T02, P2-T03). A
-- | subject, an object and a phrase's object are nominals, which may be
-- | coordinated, as a predicate's parts may (P2-T04). A noun phrase and a
-- | nominal are defined with the modifiers (`Domain.Grammar.Modifier`),
-- | since a phrase's object is one, and re-exported here, as the predicate
-- | is from `Domain.Grammar.Predicate`.
module Domain.Grammar
  ( Analysis
  , Sentence(..)
  , Clause
  , module Exports
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Domain.Grammar.Modifier (Nominal)
import Domain.Grammar.Modifier (Nominal, NounPhrase) as Exports
import Domain.Grammar.Predicate (Predicate)
import Domain.Grammar.Predicate
  ( ComplementedPart
  , Predicate
  , PredicateFields
  , PredicatePart
  , Verb
  , mkComplementedPredicate
  , mkPredicate
  , predicateComplementedParts
  , predicateParts
  , predicateShared
  , predicateSharedComplement
  , predicateSharedObject
  , predicateWords
  , simplePredicate
  ) as Exports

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
