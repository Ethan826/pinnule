-- | The Reed–Kellogg notation rules for the Phase 1 slice: from a valid
-- | analysis to one diagram per alternative (notation reference, sections
-- | 2.1 to 2.3 and 2.6). The subject goes on the baseline before a
-- | `SubjectPredicate` divider, the verb after it, and a direct object
-- | after a `DirectObject` divider. Each modifier hangs on a slant from its
-- | word's slot. Every order the analysis gives is kept.
module Features.Notation (diagrams) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (maybe)
import Domain.Diagram
  ( Branch(..)
  , Continuation
  , Diagram(..)
  , Divider(..)
  , Role(..)
  , Slot
  )
import Domain.Grammar (NounPhrase, Predicate, Sentence(..), Verb)
import Domain.Grammar.Head (headWord)
import Domain.Grammar.Modifier (nounModifierWord, verbModifierWord)
import Features.Validate (ValidAnalysis, analysisOf)

-- | One diagram per alternative, in the order of the alternatives.
diagrams ∷ ValidAnalysis → NonEmptyArray Diagram
diagrams valid = diagramOf <$> (analysisOf valid).alternatives

diagramOf ∷ Sentence → Diagram
diagramOf (SimpleSentence clause) = ClauseDiagram
  { role: Primary
  , first: phraseSlot clause.subject
  , rest: predicateContinuations clause.predicate
  }

-- | The verb's slot behind the subject–predicate divider, then the
-- | object's behind the direct-object divider when there is an object.
predicateContinuations ∷ Predicate → Array Continuation
predicateContinuations predicate = Array.cons verbContinuation
  (maybe [] objectContinuation predicate.directObject)
  where
  verbContinuation =
    { divider: SubjectPredicate Primary, slot: verbSlot predicate.verb }
  objectContinuation object =
    [ { divider: DirectObject Primary, slot: phraseSlot object } ]

verbSlot ∷ Verb → Slot
verbSlot verb =
  { words: verb.words
  , branches: slant <<< verbModifierWord <$> verb.modifiers
  }

phraseSlot ∷ NounPhrase → Slot
phraseSlot phrase =
  { words: NonEmptyArray.singleton (headWord phrase.head)
  , branches: slant <<< nounModifierWord <$> phrase.modifiers
  }

-- | A modifier's word on a slant under its slot.
slant ∷ String → Branch
slant word = Slant { role: Secondary, word }
