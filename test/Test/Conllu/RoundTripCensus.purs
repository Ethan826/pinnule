-- | What a generated clause holds, by name, so that a test can require
-- | the round trip's generator to emit every role of P2-T06b ruling 1's
-- | table, shared and own modifiers on both sides of a coordination,
-- | correlatives and understood joiners (ruling 4), and a predicate part
-- | with an auxiliary (review 1 F7).
module Test.Conllu.RoundTripCensus
  ( requiredFeatures
  , featuresOf
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (isJust, maybe)
import Domain.Grammar
  ( Clause
  , PredicatePart
  , predicateParts
  , predicateShared
  , predicateSharedObject
  )
import Domain.Grammar.Coordination (Compound(..), Coordinated, Joiner(..))
import Domain.Grammar.Modifier
  ( Appositive(..)
  , Nominal
  , NounModifier(..)
  , NounPhrase
  , PrepPhrase(..)
  , nominalConjuncts
  , nominalShared
  )
import Domain.Grammar.VerbModifier as VerbModifier

-- | Every feature the generator must emit.
requiredFeatures ∷ Array String
requiredFeatures =
  [ "compound subject"
  , "compound object"
  , "compound phrase object"
  , "compound appositive"
  , "compound predicate"
  , "compound predicate part with auxiliary"
  , "coordinated adjectives"
  , "coordinated adverbs"
  , "coordinated attributive nouns"
  , "coordinated phrases"
  , "shared premodifier"
  , "shared postmodifier"
  , "shared object"
  , "own premodifier outside"
  , "own postmodifier outside"
  , "correlative"
  , "understood joiner"
  ]

-- | The features the clause holds, each once.
featuresOf ∷ Clause → Array String
featuresOf clause = Array.nub
  (nominalFeatures "subject" clause.subject <> predicateFeatures clause)

predicateFeatures ∷ Clause → Array String
predicateFeatures clause = case predicateParts clause.predicate of
  Single part → partFeatures part
  Coordinated coordinated → compoundPredicateFeatures clause coordinated

compoundPredicateFeatures
  ∷ Clause → Coordinated PredicatePart → Array String
compoundPredicateFeatures clause coordinated = [ "compound predicate" ]
  <> joinerFeatures coordinated
  <> Array.concatMap partFeatures (items coordinated)
  <> maybe [] sharedObject (predicateSharedObject clause.predicate)
  <> Array.concatMap verbSharedFeatures shared
  <> lastOwn (NonEmptyArray.last (itemsNonEmpty coordinated))
  <> featureIf (Array.any hasAuxiliary (items coordinated))
    "compound predicate part with auxiliary"
  where
  shared = predicateShared clause.predicate
  hasAuxiliary part = NonEmptyArray.length part.verb.words > 1
  sharedObject object = [ "shared object" ] <> nominalFeatures "object" object
  lastOwn part
    | isJust part.directObject || not (Array.null part.verb.modifiers) =
        [ "own postmodifier outside" ]
    | otherwise = []

verbSharedFeatures ∷ VerbModifier.VerbModifier → Array String
verbSharedFeatures modifier = verbModifierFeatures modifier <> case modifier of
  VerbModifier.Prepositional _ → [ "shared postmodifier" ]
  _ → [ "shared premodifier" ]

partFeatures ∷ PredicatePart → Array String
partFeatures part = maybe [] (nominalFeatures "object") part.directObject
  <> Array.concatMap verbModifierFeatures part.verb.modifiers

verbModifierFeatures ∷ VerbModifier.VerbModifier → Array String
verbModifierFeatures modifier = case modifier of
  VerbModifier.Adverb _ → []
  VerbModifier.RelativeAdverb _ → []
  VerbModifier.Prepositional phrase → phraseFeatures phrase
  VerbModifier.Coordinate coordinated →
    coordinatedVerbModifierFeatures coordinated

coordinatedVerbModifierFeatures
  ∷ Coordinated VerbModifier.VerbModifier → Array String
coordinatedVerbModifierFeatures coordinated = joinerFeatures coordinated
  <> Array.concatMap verbModifierFeatures (items coordinated)
  <> [ verbCoordinatedName coordinated.first ]

verbCoordinatedName ∷ VerbModifier.VerbModifier → String
verbCoordinatedName modifier = case modifier of
  VerbModifier.Prepositional _ → "coordinated phrases"
  _ → "coordinated adverbs"

nominalFeatures ∷ String → Nominal → Array String
nominalFeatures role nominal = case nominalConjuncts nominal of
  Single phrase → nounPhraseFeatures phrase
  Coordinated coordinated → compoundFeatures role coordinated
    (nominalShared nominal)

compoundFeatures
  ∷ String → Coordinated NounPhrase → Array NounModifier → Array String
compoundFeatures role coordinated shared = [ "compound " <> role ]
  <> joinerFeatures coordinated
  <> Array.concatMap nounPhraseFeatures (items coordinated)
  <> Array.concatMap sharedFeatures shared
  <> ownOutside coordinated

-- | Own modifiers where a shared one could stand: before the first
-- | conjunct, or after the last.
ownOutside ∷ Coordinated NounPhrase → Array String
ownOutside coordinated =
  featureIf before "own premodifier outside"
    <> featureIf after "own postmodifier outside"
  where
  before = Array.any isOwnPremodifier coordinated.first.modifiers
  after = Array.any isPostmodifier
    (NonEmptyArray.last (itemsNonEmpty coordinated)).modifiers

-- | The feature, if it holds.
featureIf ∷ Boolean → String → Array String
featureIf holds name = if holds then [ name ] else []

sharedFeatures ∷ NounModifier → Array String
sharedFeatures modifier = modifierFeatures modifier
  <>
    if isPostmodifier modifier then [ "shared postmodifier" ]
    else [ "shared premodifier" ]

nounPhraseFeatures ∷ NounPhrase → Array String
nounPhraseFeatures phrase = Array.concatMap modifierFeatures phrase.modifiers
  <> maybe [] appositiveFeatures phrase.appositive

appositiveFeatures ∷ Appositive → Array String
appositiveFeatures appositive = case appositive of
  SimpleAppositive _ → []
  CompoundAppositive _ → [ "compound appositive" ]

modifierFeatures ∷ NounModifier → Array String
modifierFeatures modifier = case modifier of
  Prepositional phrase → phraseFeatures phrase
  Coordinate coordinated → coordinatedModifierFeatures coordinated
  _ → []

coordinatedModifierFeatures ∷ Coordinated NounModifier → Array String
coordinatedModifierFeatures coordinated = joinerFeatures coordinated
  <> Array.concatMap modifierFeatures (items coordinated)
  <> [ coordinatedName coordinated.first ]

coordinatedName ∷ NounModifier → String
coordinatedName modifier = case modifier of
  Adjective _ → "coordinated adjectives"
  AttributiveNoun _ → "coordinated attributive nouns"
  _ → "coordinated phrases"

phraseFeatures ∷ PrepPhrase → Array String
phraseFeatures (PrepPhrase phrase) = nominalFeatures "phrase object"
  phrase.object

joinerFeatures ∷ ∀ a. Coordinated a → Array String
joinerFeatures coordinated =
  featureIf (isJust coordinated.correlative) "correlative"
    <> featureIf (Array.any isUnderstood joiners) "understood joiner"
  where
  joiners = map _.joiner (NonEmptyArray.toArray coordinated.rest)
  isUnderstood joiner = case joiner of
    Understood _ → true
    Conjunction _ → false

isOwnPremodifier ∷ NounModifier → Boolean
isOwnPremodifier modifier = case modifier of
  Article _ → false
  _ → not (isPostmodifier modifier)

isPostmodifier ∷ NounModifier → Boolean
isPostmodifier modifier = case modifier of
  Prepositional _ → true
  Coordinate coordinated → isPostmodifier coordinated.first
  _ → false

items ∷ ∀ a. Coordinated a → Array a
items coordinated = NonEmptyArray.toArray (itemsNonEmpty coordinated)

itemsNonEmpty ∷ ∀ a. Coordinated a → NonEmptyArray.NonEmptyArray a
itemsNonEmpty coordinated =
  NonEmptyArray.cons coordinated.first (map _.item coordinated.rest)
