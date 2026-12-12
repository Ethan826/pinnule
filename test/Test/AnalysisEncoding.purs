-- | An analysis written out as a JSON v2 document (P2-T01 ruling 1, P2-T02
-- | ruling 1, P2-T03 ruling 1), so that generated analyses reach layout
-- | through the decoder as an author's would (review round 1, F5). Every
-- | adjective, adverb and preposition is written as a word object with
-- | its list of modifiers, which the format reads the same as the string
-- | when the list is empty; a test that decodes the text back to the
-- | analysis it came from checks this writer as well. Strings escape only
-- | the quotation mark and the backslash (`Test.AnalysisText`). What
-- | P3-T01, P3-T02b and P3-T02c add is written as they spell it.
module Test.AnalysisEncoding (encodedAnalysis) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), maybe)
import Domain.Grammar
  ( Analysis
  , Clause
  , ComplementedPart
  , Predicate
  , Sentence(..)
  , predicateComplementedParts
  , predicateShared
  , predicateSharedObject
  )
import Domain.Grammar.Complement (Attribute(..), Complement(..))
import Domain.Grammar.Coordination
  ( Compound(..)
  , Coordinated
  , Joiner(Conjunction)
  )
import Domain.Grammar.Coordination as Coordination
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Relative (RelativeClause, relativeClauseOf)
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , Appositive(..)
  , AppositivePhrase
  , CompoundAppositive
  , Nominal
  , NounModifier(..)
  , NounPhrase
  , PrepPhrase(..)
  , nominalConjuncts
  , nominalShared
  )
import Domain.Grammar.Possessive (Possessive, PossessiveModifier(..))
import Domain.Grammar.Possessive as Possession
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Domain.Grammar.Word (nameWordText)
import Test.AnalysisText (categorized, field, list, object, quoted)

-- | The analysis as a format 2 document.
encodedAnalysis ∷ Analysis → String
encodedAnalysis analysis = object
  [ field "format" "2"
  , field "sentence" (quoted analysis.sentence)
  , field "alternatives"
      (list (map sentence (NonEmptyArray.toArray analysis.alternatives)))
  ]

sentence ∷ Sentence → String
sentence (SimpleSentence clause) = clauseOf clause

clauseOf ∷ Clause → String
clauseOf clause = object
  [ field "subject" (nominal clause.subject)
  , field "predicate" (predicateOf clause.predicate)
  ]

-- | A predicate: one part's fields, or the `conjuncts` form (P2-T04
-- | ruling 1).
predicateOf ∷ Predicate → String
predicateOf predicate = case predicateComplementedParts predicate of
  Single part → object (partFields part)
  Coordinated parts → object (coordinatedFields parts)
  where
  coordinatedFields parts = fieldsOf parts <> sharedObject
  fieldsOf parts = coordinationFields (object <<< partFields) parts shared
  shared = map verbModifier (predicateShared predicate)
  sharedObject = maybe []
    (pure <<< field "sharedObject" <<< nominal)
    (predicateSharedObject predicate)

partFields ∷ ComplementedPart → Array String
partFields part =
  [ field "verb" (verbObject part.verb.words part.verb.modifiers)
  , field "directObject" (maybe "null" nominal part.directObject)
  ]
    <> maybe [] (pure <<< complementField) part.complement
  where
  verbObject words modifiers = object
    [ field "words" (list (map quoted (NonEmptyArray.toArray words)))
    , field "modifiers" (list (map verbModifier modifiers))
    ]

-- | A complement under the key of its kind (P3-T01 ruling 1).
complementField ∷ Complement → String
complementField complement = case complement of
  Subjective attributes → field "subjectiveComplement" (attributesOf attributes)
  Objective attributes → field "objectiveComplement" (attributesOf attributes)
  where
  attributesOf found = case found of
    Single attribute → attributeOf attribute
    Coordinated coordinated →
      object (coordinationFields attributeOf coordinated [])

attributeOf ∷ Attribute → String
attributeOf attribute = case attribute of
  NounAttribute phrase → nounPhrase phrase
  AdjectiveAttribute (AdjectivePhrase adjective) →
    categorized "adjective" (wordObject adjective.word adjective.modifiers)

-- | A nominal: its noun phrase, or the `conjuncts` form.
nominal ∷ Nominal → String
nominal written = case nominalConjuncts written of
  Single phrase → nounPhrase phrase
  Coordinated phrases → object (coordinatedFields phrases)
  where
  coordinatedFields phrases = coordinationFields nounPhrase phrases shared
  shared = map nounModifier (nominalShared written)

-- | The fields of a coordination: its conjuncts, joiners, correlative
-- | and shared modifiers, the last two only when there are any.
coordinationFields
  ∷ ∀ a. (a → String) → Coordinated a → Array String → Array String
coordinationFields itemOf coordinated shared =
  [ field "conjuncts" (list (map itemOf items))
  , field "joiners" (list (map (joinerOf <<< _.joiner) gaps))
  ]
    <> maybe [] (pure <<< field "correlative" <<< quoted)
      coordinated.correlative
    <> (if Array.null shared then [] else sharedFields)
  where
  sharedFields = [ field "shared" (list shared) ]
  gaps = NonEmptyArray.toArray coordinated.rest
  items = Array.cons coordinated.first (map _.item gaps)

joinerOf ∷ Joiner → String
joinerOf joiner = case joiner of
  Conjunction word → categorized "conjunction" (quoted word)
  Coordination.Understood word → categorized "understood" (quoted word)

nounPhrase ∷ NounPhrase → String
nounPhrase phrase = object
  ( [ field "head" (headOf phrase.head)
    , field "modifiers" (list (map nounModifier phrase.modifiers))
    ]
      <> maybe [] (pure <<< field "appositive" <<< appositiveOf)
        phrase.appositive
  )

-- | An appositive: a noun phrase, or the `conjuncts` form (P2-T05b ruling
-- | 5).
appositiveOf ∷ Appositive → String
appositiveOf appositive = case appositive of
  SimpleAppositive simple → appositivePhrase simple
  CompoundAppositive compound → compoundObject compound

-- | A compound appositive's conjuncts, joiners and shared modifiers.
compoundObject ∷ CompoundAppositive → String
compoundObject compound = object
  ( coordinationFields appositivePhrase
      { first: compound.first, rest: compound.rest, correlative: Nothing }
      (map nounModifier compound.shared)
  )

appositivePhrase ∷ AppositivePhrase → String
appositivePhrase appositive = object
  [ field "head" (headOf appositive.head)
  , field "modifiers" (list (map nounModifier appositive.modifiers))
  ]

headOf ∷ Head → String
headOf head = case head of
  Noun word → categorized "noun" (quoted word)
  Pronoun word → categorized "pronoun" (quoted word)
  Name words → categorized "name" (wordList words)
  Relative word → categorized "relative" (quoted word)
  Understood understood → categorized "understood" (headOf understood)
  where
  wordList words =
    list (map (quoted <<< nameWordText) (NonEmptyArray.toArray words))

-- | A possessive: its head and its modifiers (P2-T05 ruling 3).
possessiveOf ∷ Possessive → String
possessiveOf (Possession.Possessive possessive) = categorized "possessive"
  ( object
      [ field "head" (headOf possessive.head)
      , field "modifiers" (list (map ofPossessive possessive.modifiers))
      ]
  )
  where
  ofPossessive modifier = case modifier of
    PossessiveArticle word → categorized "article" (quoted word)
    PossessiveAdjective (AdjectivePhrase adjective) → categorized "adjective"
      (wordObject adjective.word adjective.modifiers)
    PossessiveNoun word → categorized "noun" (quoted word)
    NestedPossessive nested → possessiveOf nested

nounModifier ∷ NounModifier → String
nounModifier modifier = case modifier of
  Article word → categorized "article" (quoted word)
  Adjective (AdjectivePhrase adjective) →
    categorized "adjective" (wordObject adjective.word adjective.modifiers)
  AttributiveNoun word → categorized "noun" (quoted word)
  Prepositional phrase → categorized "phrase" (prepPhrase phrase)
  Coordinate coordinated → modifiersOf nounModifier coordinated
  Possessive possessive → possessiveOf possessive
  RelativeClause relative → relativeClauseJson relative
  RelativePossessive word → categorized "relative" (quoted word)

relativeClauseJson ∷ RelativeClause → String
relativeClauseJson relative =
  categorized "relativeClause" (clauseOf (relativeClauseOf relative))

verbModifier ∷ VerbModifier → String
verbModifier modifier = case modifier of
  VerbModifier.Adverb adverb → adverbOf adverb
  VerbModifier.Prepositional phrase → categorized "phrase" (prepPhrase phrase)
  VerbModifier.Coordinate coordinated → modifiersOf verbModifier coordinated
  VerbModifier.RelativeAdverb word → categorized "relative" (quoted word)

-- | Coordinated modifiers: their conjuncts and joiners (P2-T04b ruling
-- | 1).
modifiersOf ∷ ∀ a. (a → String) → Coordinated a → String
modifiersOf itemOf coordinated =
  categorized "coordinated" (object (coordinationFields itemOf coordinated []))

adverbOf ∷ AdverbPhrase → String
adverbOf (AdverbPhrase adverb) =
  categorized "adverb" (wordObject adverb.word adverb.modifiers)

prepPhrase ∷ PrepPhrase → String
prepPhrase (PrepPhrase phrase) = object
  [ field "preposition"
      (wordObject phrase.preposition.word phrase.preposition.modifiers)
  , field "object" (nominal phrase.object)
  , field "modifiers" (list (map adverbOf phrase.phraseModifiers))
  ]

-- | A word with its adverbs.
wordObject ∷ String → Array AdverbPhrase → String
wordObject word modifiers = object
  [ field "word" (quoted word)
  , field "modifiers" (list (map adverbOf modifiers))
  ]
