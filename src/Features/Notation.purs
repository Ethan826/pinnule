-- | The Reed–Kellogg notation rules: from a valid analysis to one diagram
-- | per alternative (notation reference, sections 2.1 to 2.3, 2.6 to 2.8,
-- | 2.13 and 2.14). The subject goes on the baseline before a
-- | `SubjectPredicate` divider, the verb after it, and a direct object
-- | after a `DirectObject` divider. Each modifier hangs on a slant from its
-- | word's slot, and each adverb of an adjective or an adverb hangs on a
-- | slant from its principal's slant. A prepositional phrase hangs as a
-- | `Phrase` branch whose object is a part like any other, the adverbs of
-- | its preposition as the preposition's dependents and those of the
-- | whole phrase as its phrase dependents (P2-T03 ruling 3). A
-- | coordination is a fork (P2-T04 ruling 4): a subject closes into the
-- | divider; a predicate, a direct object and a phrase's object open
-- | after theirs, and a predicate whose parts share an object closes
-- | again before it. Coordinated modifiers hang as one `Coordination`
-- | branch (P2-T04b ruling 2). An understood joiner is labelled in
-- | parentheses, "(and)" (owner decision 8). Every order the analysis
-- | gives is kept.
module Features.Notation (diagrams) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe, isJust, maybe)
import Domain.Diagram
  ( Branch(..)
  , Conjunct
  , Continuation
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Role(..)
  , Sides(..)
  , Slot
  )
import Domain.Grammar
  ( Predicate
  , PredicatePart
  , Sentence(..)
  , Verb
  , predicateParts
  , predicateShared
  , predicateSharedObject
  )
import Domain.Grammar.Coordination (Compound(..), Coordinated, Joiner(..))
import Domain.Grammar.Head (headWord)
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , Nominal
  , NounModifier(..)
  , NounPhrase
  , PrepPhrase(..)
  , nominalConjuncts
  , nominalShared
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
  , first: nominalPart Primary Closing clause.subject
  , rest: predicateContinuations clause.predicate
  }

-- | The predicate behind the subject–predicate divider: one part's verb,
-- | then its object behind the direct-object divider, or a fork of the
-- | parts, then the shared object behind that divider.
predicateContinuations ∷ Predicate → Array Continuation
predicateContinuations predicate = case predicateParts predicate of
  Single part → behindDivider (plainVerb part) part.directObject
  Coordinated parts → behindDivider (partsFork predicate parts) sharedObject
  where
  sharedObject = predicateSharedObject predicate
  plainVerb part = Plain (verbSlot part.verb)
  behindDivider slot object = Array.cons
    { divider: SubjectPredicate Primary, slot }
    (objectContinuations Primary object)

-- | The predicate's parts as a fork that opens after the divider, and
-- | closes again before a shared object.
partsFork ∷ Predicate → Coordinated PredicatePart → Part
partsFork predicate parts = Forked
  { role: Primary
  , joinerRole: Connector
  , sides
  , first: partConjunct parts.first
  , rest: map (gapWith partConjunct) parts.rest
  , correlative: parts.correlative
  , shared: verbModifierBranch <$> predicateShared predicate
  }
  where
  shares = isJust (predicateSharedObject predicate)
  sides = if shares then OpeningAndClosing else Opening

-- | A predicate part's line: its verb, then its object behind the
-- | direct-object divider.
partConjunct ∷ PredicatePart → Conjunct
partConjunct part =
  { first: verbSlot part.verb
  , rest: objectContinuations Primary part.directObject
  }

-- | The object, if there is one, behind a direct-object divider.
objectContinuations ∷ Role → Maybe Nominal → Array Continuation
objectContinuations role = maybe [] objectContinuation
  where
  objectContinuation object =
    [ { divider: DirectObject role, slot: nominalPart role Opening object } ]

-- | A nominal in the role given: its one noun phrase's slot, or a fork of
-- | its conjuncts on the side given with its shared modifiers.
nominalPart ∷ Role → Sides → Nominal → Part
nominalPart role sides nominal = case nominalConjuncts nominal of
  Single phrase → Plain (phraseSlot phrase)
  Coordinated phrases → nominalFork role sides nominal phrases

-- | The nominal's noun phrases as a fork on the side given, its shared
-- | modifiers hanging from the merged segment.
nominalFork ∷ Role → Sides → Nominal → Coordinated NounPhrase → Part
nominalFork role sides nominal phrases = Forked
  { role
  , joinerRole: Connector
  , sides
  , first: alone phrases.first
  , rest: map (gapWith alone) phrases.rest
  , correlative: phrases.correlative
  , shared: nounModifierBranch <$> nominalShared nominal
  }
  where
  alone phrase = { first: phraseSlot phrase, rest: [] }

-- | A gap's label and the conjunct after it.
gapWith
  ∷ ∀ a
  . (a → Conjunct)
  → { joiner ∷ Joiner, item ∷ a }
  → { joiner ∷ String, conjunct ∷ Conjunct }
gapWith conjunctOf gap =
  { joiner: joinerLabel gap.joiner, conjunct: conjunctOf gap.item }

-- | A written conjunction as written; an understood one in parentheses
-- | (owner decision 8).
joinerLabel ∷ Joiner → String
joinerLabel joiner = case joiner of
  Conjunction word → word
  Understood word → "(" <> word <> ")"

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
  Coordinate coordinated → coordinationBranch nounModifierBranch coordinated

verbModifierBranch ∷ VerbModifier → Branch
verbModifierBranch modifier = case modifier of
  VerbModifier.Adverb adverb → adverbBranch Secondary adverb
  VerbModifier.Prepositional phrase → phraseBranch Secondary phrase
  VerbModifier.Coordinate coordinated →
    coordinationBranch verbModifierBranch coordinated

-- | Coordinated modifiers as one branch: each conjunct the branch it
-- | would be alone, on a `Secondary` slant, the line crossing them
-- | `Connector`, each gap labelled as a fork's is (P2-T04b ruling 2).
coordinationBranch ∷ ∀ a. (a → Branch) → Coordinated a → Branch
coordinationBranch branchOf coordinated = Coordination
  { role: Secondary
  , joinerRole: Connector
  , first: branchOf coordinated.first
  , rest: map gapOf coordinated.rest
  }
  where
  gapOf gap = { joiner: joinerLabel gap.joiner, branch: branchOf gap.item }

-- | The phrase in the role given: the preposition's adverbs hang from its
-- | slant and the whole phrase's below its junction, in that role
-- | (P2-T03 ruling 3); its object is a part whose own modifiers hang as
-- | any slot's do, and which opens as a fork when it is compound (P2-T04
-- | ruling 4).
phraseBranch ∷ Role → PrepPhrase → Branch
phraseBranch role (PrepPhrase phrase) = Phrase
  { role
  , preposition: phrase.preposition.word
  , dependents: adverbBranch role <$> phrase.preposition.modifiers
  , object: nominalPart role Opening phrase.object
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
