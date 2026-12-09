-- | The Reed–Kellogg notation rules: from a valid analysis to one diagram
-- | per alternative (notation reference, sections 2.1 to 2.3, 2.6 to 2.8,
-- | 2.13, 2.14, 2.17 and 2.21). The subject goes on the baseline before a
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
-- | branch (P2-T04b ruling 2). An understood joiner is labeled in
-- | parentheses, "(and)" (owner decision 8). A name is one word of its
-- | slot, a possessive a slant whose modifiers hang from it as an
-- | adjective's adverbs do, and an appositive its slot's appositive
-- | (P2-T05), a compound one a fork (P2-T05b,
-- | `Features.Notation.Appositives`). A complement follows its verb, or
-- | its object, behind a `Complement` divider (P3-T01 rulings 3 to 5,
-- | `Features.Notation.Complements`). Every order the analysis gives is
-- | kept.
module Features.Notation (diagrams) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), isJust, maybe)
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
  ( ComplementedPart
  , Predicate
  , Sentence(..)
  , Verb
  , predicateComplementedParts
  , predicateShared
  , predicateSharedComplement
  , predicateSharedObject
  )
import Domain.Grammar.Complement (Complement(..))
import Domain.Grammar.Coordination (Compound(..), Coordinated, Joiner)
import Domain.Grammar.Head (headLabel)
import Domain.Grammar.Modifier
  ( Nominal
  , NounModifier(..)
  , NounPhrase
  , PrepPhrase(..)
  , nominalConjuncts
  , nominalShared
  )
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Features.Notation.Appositives (appositionOf, joinerLabel)
import Features.Notation.Complements (complementContinuations)
import Features.Notation.Slants
  ( adjectiveBranch
  , adverbBranch
  , possessiveBranch
  , slant
  )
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

-- | The predicate behind the subject–predicate divider: one part's verb
-- | and what follows it, or a fork of the parts, then the shared object
-- | behind the direct-object divider or the shared complement behind the
-- | complement divider.
predicateContinuations ∷ Predicate → Array Continuation
predicateContinuations predicate =
  case predicateComplementedParts predicate of
    Single part → onePart part
    Coordinated parts → behindDivider (partsFork predicate parts) shares
  where
  onePart part = behindDivider (Plain (verbSlot part.verb)) (partRest part)
  shares = objectContinuations Primary Opening (predicateSharedObject predicate)
    <> complementContinuations (phraseSlot Primary Opening)
      (Subjective <$> predicateSharedComplement predicate)
  behindDivider slot rest =
    Array.cons { divider: SubjectPredicate Primary, slot } rest

-- | What follows a part's verb: its object behind the direct-object
-- | divider, then its complement behind the complement divider. An
-- | object before an objective complement closes again, if compound,
-- | before the complement's divider, which every conjunct shares.
partRest ∷ ComplementedPart → Array Continuation
partRest part =
  objectContinuations Primary objectSides part.directObject
    <> complementContinuations (phraseSlot Primary Opening) part.complement
  where
  objectSides = maybe Opening sidesBefore part.complement
  sidesBefore complement = case complement of
    Subjective _ → Opening
    Objective _ → OpeningAndClosing

-- | The predicate's parts as a fork that opens after the divider, and
-- | closes again before a shared object or complement.
partsFork ∷ Predicate → Coordinated ComplementedPart → Part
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
    || isJust (predicateSharedComplement predicate)
  sides = if shares then OpeningAndClosing else Opening

-- | A predicate part's line: its verb, then its object and complement.
partConjunct ∷ ComplementedPart → Conjunct
partConjunct part = { first: verbSlot part.verb, rest: partRest part }

-- | The object, if there is one, behind a direct-object divider, a
-- | compound one on the sides given.
objectContinuations ∷ Role → Sides → Maybe Nominal → Array Continuation
objectContinuations role sides = maybe [] objectContinuation
  where
  objectContinuation object =
    [ { divider: DirectObject role, slot: nominalPart role sides object } ]

-- | A nominal in the role given: its one noun phrase's slot, or a fork of
-- | its conjuncts on the side given with its shared modifiers.
nominalPart ∷ Role → Sides → Nominal → Part
nominalPart role sides nominal = case nominalConjuncts nominal of
  Single phrase → Plain (phraseSlot role sides phrase)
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
  alone phrase = { first: phraseSlot role sides phrase, rest: [] }

-- | A gap's label and the conjunct after it.
gapWith
  ∷ ∀ a
  . (a → Conjunct)
  → { joiner ∷ Joiner, item ∷ a }
  → { joiner ∷ String, conjunct ∷ Conjunct }
gapWith conjunctOf gap =
  { joiner: joinerLabel gap.joiner, conjunct: conjunctOf gap.item }

verbSlot ∷ Verb → Slot
verbSlot verb =
  { words: verb.words
  , branches: verbModifierBranch <$> verb.modifiers
  , appositive: Nothing
  }

-- | The head written as one label, a name's words joined by single
-- | spaces, its modifiers hanging under it, and its appositive after it
-- | with the appositive's own (P2-T05 rulings 1 and 4), in the role and
-- | on the sides of the part the slot fills (P2-T05b ruling 4).
phraseSlot ∷ Role → Sides → NounPhrase → Slot
phraseSlot role sides phrase =
  { words: NonEmptyArray.singleton (headLabel phrase.head)
  , branches: nounModifierBranch <$> phrase.modifiers
  , appositive: apposition <$> phrase.appositive
  }
  where
  apposition = appositionOf nounModifierBranch role sides

-- | A slot's modifier hangs on a `Secondary` slant (reference 2.6).
nounModifierBranch ∷ NounModifier → Branch
nounModifierBranch modifier = case modifier of
  Article word → slant Secondary word []
  Adjective adjective → adjectiveBranch Secondary adjective
  AttributiveNoun word → slant Secondary word []
  Prepositional phrase → phraseBranch Secondary phrase
  Coordinate coordinated → coordinationBranch nounModifierBranch coordinated
  Possessive possessive → possessiveBranch possessive

verbModifierBranch ∷ VerbModifier → Branch
verbModifierBranch modifier = case modifier of
  VerbModifier.Adverb adverb → adverbBranch Secondary adverb
  VerbModifier.Prepositional phrase → phraseBranch Secondary phrase
  VerbModifier.Coordinate coordinated →
    coordinationBranch verbModifierBranch coordinated

-- | Coordinated modifiers as one branch: each conjunct the branch it
-- | would be alone, on a `Secondary` slant, the line crossing them
-- | `Connector`, each gap labeled as a fork's is (P2-T04b ruling 2).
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
