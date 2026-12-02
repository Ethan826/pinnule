-- | The Reed–Kellogg notation rules: from a valid analysis to one diagram
-- | per alternative (notation reference, sections 2.1 to 2.3 and 2.6 to
-- | 2.8). The subject goes on the baseline before a `SubjectPredicate`
-- | divider, the verb after it, and a direct object after a
-- | `DirectObject` divider. Each modifier hangs on a slant from its word's
-- | slot, and each adverb of an adjective or an adverb hangs on a slant
-- | from its principal's slant. A prepositional phrase hangs as a
-- | `Phrase` branch whose object is a slot like any other, the adverbs of
-- | its preposition as the preposition's dependents and those of the
-- | whole phrase as its phrase dependents (P2-T03 ruling 3). Every order
-- | the analysis gives is kept.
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
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , NounModifier(..)
  , PrepPhrase(..)
  )
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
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
  { words: verb.words, branches: verbModifierBranch <$> verb.modifiers }

phraseSlot ∷ NounPhrase → Slot
phraseSlot phrase =
  { words: NonEmptyArray.singleton (headWord phrase.head)
  , branches: nounModifierBranch <$> phrase.modifiers
  }

-- | A slot's modifier hangs on a `Secondary` slant (reference 2.6).
nounModifierBranch ∷ NounModifier → Branch
nounModifierBranch modifier = case modifier of
  Article word → slant Secondary word []
  Adjective adjective → adjectiveBranch Secondary adjective
  AttributiveNoun word → slant Secondary word []
  Prepositional phrase → phraseBranch Secondary phrase

verbModifierBranch ∷ VerbModifier → Branch
verbModifierBranch modifier = case modifier of
  VerbModifier.Adverb adverb → adverbBranch Secondary adverb
  VerbModifier.Prepositional phrase → phraseBranch Secondary phrase

-- | The phrase in the role given: the preposition's adverbs hang from its
-- | slant and the whole phrase's below its junction, in that role
-- | (P2-T03 ruling 3); its object is a slot whose own modifiers hang as
-- | any slot's do.
phraseBranch ∷ Role → PrepPhrase → Branch
phraseBranch role (PrepPhrase phrase) = Phrase
  { role
  , preposition: phrase.preposition.word
  , dependents: adverbBranch role <$> phrase.preposition.modifiers
  , object: phraseSlot phrase.object
  , phraseDependents: adverbBranch role <$> phrase.phraseModifiers
  }

-- | The adjective's slant in the role given, its adverbs' slants hanging
-- | from it in the same role (P2-T02 ruling 3).
adjectiveBranch ∷ Role → AdjectivePhrase → Branch
adjectiveBranch role (AdjectivePhrase adjective) =
  slant role adjective.word (adverbBranch role <$> adjective.modifiers)

-- | The adverb's slant in the role given, its own adverbs' slants hanging
-- | from it in the same role, to any depth (notation reference 2.7,
-- | P2-T02 ruling 3).
adverbBranch ∷ Role → AdverbPhrase → Branch
adverbBranch role (AdverbPhrase adverb) =
  slant role adverb.word (adverbBranch role <$> adverb.modifiers)

-- | A modifier's word on a slant of the role, and the slants hanging from
-- | it.
slant ∷ Role → String → Array Branch → Branch
slant role word dependents = Slant { role, word, dependents }
