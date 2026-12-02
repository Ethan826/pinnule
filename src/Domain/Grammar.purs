-- | The grammatical analysis of a sentence, as a person or a language model
-- | writes it. Fields name the grammatical function; what fills a slot
-- | states its own category (`Domain.Grammar.Head`,
-- | `Domain.Grammar.Modifier`). Every word is written as it appears in the
-- | sentence, once per occurrence; `Features.Validate` checks that.
-- |
-- | This is version 2 of the tree (Phase 2 design, "The grammar AST"): a
-- | subject, a verb of one or more words with its adverbs and phrases, an
-- | optional direct object, and the modifiers and phrases of the subject
-- | and the object, nested (P2-T02, P2-T03). A noun phrase is defined
-- | with the modifiers (`Domain.Grammar.Modifier`), since a phrase's
-- | object is one, and re-exported here.
module Domain.Grammar
  ( Analysis
  , Sentence(..)
  , Clause
  , Predicate
  , Verb
  , module Exports
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Maybe (Maybe)
import Domain.Grammar.Modifier (NounPhrase)
import Domain.Grammar.Modifier (NounPhrase) as Exports
import Domain.Grammar.VerbModifier (VerbModifier)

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
-- |   (notation reference, section 2.2).
-- | - `predicate`: what the clause says about the subject: "conquers" in
-- |   "Love conquers." It stands right of the subject–predicate divider
-- |   (notation reference, section 2.2).
type Clause =
  { subject ∷ NounPhrase
  , predicate ∷ Predicate
  }

-- | What the clause says about its subject: a verb and, if there is one,
-- | its direct object.
-- |
-- | - `verb`: the verb with its own modifiers: "fall quietly" in "The
-- |   leaves fall quietly." It is written on the baseline right of the
-- |   subject–predicate divider (notation reference, section 2.2).
-- | - `directObject`: what receives the action, if there is one: "writing"
-- |   in "Clear thinking makes clear writing." It stands behind the
-- |   direct-object divider (notation reference, section 2.3).
type Predicate =
  { verb ∷ Verb
  , directObject ∷ Maybe NounPhrase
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
