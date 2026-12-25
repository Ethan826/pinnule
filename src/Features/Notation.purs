-- | The Reed–Kellogg notation rules: from a valid analysis to one diagram
-- | per alternative (notation reference, sections 2.1 to 2.3, 2.6 to 2.8,
-- | 2.13, 2.14, 2.17, 2.19 and 2.21). The subject goes on the baseline
-- | before a `SubjectPredicate` divider, the verb after it, and a direct
-- | object after a `DirectObject` divider. Each modifier hangs on a slant
-- | from its word's slot, and each adverb of an adjective or an adverb
-- | hangs on a slant from its principal's slant. A prepositional phrase
-- | hangs as a `Phrase` branch whose object is a part like any other
-- | (P2-T03 ruling 3). A coordination is a fork (P2-T04 ruling 4);
-- | coordinated modifiers hang as one `Coordination` branch (P2-T04b
-- | ruling 2), an understood joiner labeled in parentheses (owner decision
-- | 8). A name is one word of its slot, a possessive a slant, and an
-- | appositive its slot's appositive (P2-T05, P2-T05b,
-- | `Features.Notation.Appositives`). A complement follows its verb, or
-- | its object, behind a `Complement` divider (P3-T01,
-- | `Features.Notation.Complements`). A relative clause is a clause of its
-- | noun's slot, drawn on its own `Secondary` baseline, dividers and all,
-- | and the slot holding its relative word is its port (P3-T02b ruling 4,
-- | `Features.Notation.Relatives`). Every order the analysis gives is
-- | kept.
module Features.Notation (diagrams) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), isJust, maybe)
import Domain.Diagram
  ( Baseline
  , Branch(..)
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
  ( Clause
  , ComplementedPart
  , Predicate
  , Sentence(..)
  , Verb
  , predicateComplementedParts
  , predicateShared
  , predicateSharedComplement
  , predicateSharedObject
  )
import Domain.Grammar.Complement (Complement(..))
import Domain.Grammar.Coordination (Compound(..), Coordinated)
import Domain.Grammar.Head (headLabel)
import Domain.Grammar.Modifier
  ( Nominal
  , NounModifier(..)
  , NounPhrase
  , PrepPhrase(..)
  , nominalConjuncts
  , nominalShared
  )
import Domain.Grammar.Relative (relativeClauseOf)
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Features.Notation.Appositives (appositionOf)
import Features.Notation.Complements (complementContinuations)
import Features.Notation.Relatives
  ( hungFromVerb
  , nounPort
  , sortedModifiers
  , strayClauseLabel
  , verbPort
  , whoseFirst
  )
import Features.Notation.Slants
  ( adjectiveBranch
  , adverbBranch
  , coordinationBranch
  , gapWith
  , possessiveBranch
  , slant
  )
import Features.Validate (ValidAnalysis, analysisOf)

-- | One diagram per alternative, in the order of the alternatives.
diagrams ∷ ValidAnalysis → NonEmptyArray Diagram
diagrams valid = diagramOf <$> (analysisOf valid).alternatives

diagramOf ∷ Sentence → Diagram
diagramOf (SimpleSentence clause) = ClauseDiagram
  (clauseBaseline Primary clause)

-- | A clause on a baseline of the role given: the sentence's, `Primary`,
-- | or a relative clause's, `Secondary`, its dividers in that role too.
clauseBaseline ∷ Role → Clause → Baseline
clauseBaseline role clause =
  { role
  , first: nominalPart role Closing clause.subject
  , rest: predicateContinuations role clause.predicate
  }

-- | The predicate behind the subject–predicate divider: one part's verb
-- | and what follows it, or a fork of the parts, then the shared object
-- | behind the direct-object divider or the shared complement behind the
-- | complement divider.
predicateContinuations ∷ Role → Predicate → Array Continuation
predicateContinuations role predicate =
  case predicateComplementedParts predicate of
    Single part → onePart part
    Coordinated parts → behindDivider (partsFork role predicate parts) shares
  where
  onePart part = behindDivider (Plain (verbSlot part.verb)) (partRest role part)
  shares = objectContinuations role Opening (predicateSharedObject predicate)
    <> complementContinuations role (phraseSlot role Opening)
      (Subjective <$> predicateSharedComplement predicate)
  behindDivider slot rest =
    Array.cons { divider: SubjectPredicate role, slot } rest

-- | What follows a part's verb: its object behind the direct-object
-- | divider, then its complement behind the complement divider. An
-- | object before an objective complement closes again, if compound,
-- | before the complement's divider, which every conjunct shares.
partRest ∷ Role → ComplementedPart → Array Continuation
partRest role part =
  objectContinuations role objectSides part.directObject
    <> complementContinuations role (phraseSlot role Opening) part.complement
  where
  objectSides = maybe Opening sidesBefore part.complement
  sidesBefore complement = case complement of
    Subjective _ → Opening
    Objective _ → OpeningAndClosing

-- | The predicate's parts as a fork that opens after the divider, and
-- | closes again before a shared object or complement.
partsFork ∷ Role → Predicate → Coordinated ComplementedPart → Part
partsFork role predicate parts = Forked
  { role
  , joinerRole: Connector
  , sides
  , first: partConjunct parts.first
  , rest: map (gapWith sides partConjunct) parts.rest
  , correlative: parts.correlative
  , shared: verbModifierBranch <$> predicateShared predicate
  }
  where
  shares = isJust (predicateSharedObject predicate)
    || isJust (predicateSharedComplement predicate)
  sides = if shares then OpeningAndClosing else Opening
  partConjunct part = { first: verbSlot part.verb, rest: partRest role part }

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
  , rest: map (gapWith sides alone) phrases.rest
  , correlative: phrases.correlative
  , shared: nounModifierBranch <$> nominalShared nominal
  }
  where
  alone ∷ NounPhrase → Conjunct
  alone phrase = { first: phraseSlot role sides phrase, rest: [] }

verbSlot ∷ Verb → Slot
verbSlot verb =
  { words: verb.words
  , branches: verbModifierBranch <$> hungFromVerb verb.modifiers
  , appositive: Nothing
  , clauses: []
  , port: verbPort verb.modifiers
  }

-- | The head written as one label, a name's words joined by single
-- | spaces, its modifiers hanging under it, its relative clauses pending
-- | on it, and its appositive after it with the appositive's own (P2-T05
-- | rulings 1 and 4), in the role and on the sides of the part the slot
-- | fills (P2-T05b ruling 4). A relative word's slot is its clause's port.
phraseSlot ∷ Role → Sides → NounPhrase → Slot
phraseSlot role sides phrase =
  { words: NonEmptyArray.singleton (headLabel phrase.head)
  , branches: nounModifierBranch <$> whoseFirst sorted.others
  , appositive: apposition <$> phrase.appositive
  , clauses: clauseBaseline Secondary <<< relativeClauseOf <$> sorted.clauses
  , port: nounPort phrase.head phrase.modifiers
  }
  where
  sorted = sortedModifiers phrase.modifiers
  apposition = appositionOf nounModifierBranch role sides

-- | A slot's modifier hangs on a `Secondary` slant (reference 2.6). A
-- | relative clause never reaches here past validation; see
-- | `Features.Notation.Relatives`.
nounModifierBranch ∷ NounModifier → Branch
nounModifierBranch modifier = case modifier of
  Article word → slant Secondary word []
  Adjective adjective → adjectiveBranch Secondary adjective
  AttributiveNoun word → slant Secondary word []
  Prepositional phrase → phraseBranch Secondary phrase
  Coordinate coordinated → coordinationBranch nounModifierBranch coordinated
  Possessive possessive → possessiveBranch possessive
  RelativeClause relative → slant Secondary (strayClauseLabel relative) []
  RelativePossessive word → slant Secondary word []

verbModifierBranch ∷ VerbModifier → Branch
verbModifierBranch modifier = case modifier of
  VerbModifier.Adverb adverb → adverbBranch Secondary adverb
  VerbModifier.Prepositional phrase → phraseBranch Secondary phrase
  VerbModifier.Coordinate coordinated →
    coordinationBranch verbModifierBranch coordinated
  VerbModifier.RelativeAdverb word → slant Secondary word []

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
