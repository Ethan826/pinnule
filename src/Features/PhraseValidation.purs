-- | Places where a phrase has more whole-phrase adverbs than the print
-- | draws (G4a ruling 6), including phrases inside relative clauses.
module Features.PhraseValidation (excessAdverbs) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe, maybe)
import Domain.Grammar
  ( Clause
  , ComplementedPart
  , Nominal
  , NounPhrase
  , Predicate
  , Sentence(..)
  , predicateComplementedParts
  , predicateShared
  , predicateSharedComplement
  , predicateSharedObject
  )
import Domain.Grammar.Complement (Attribute(..), Complement(..))
import Domain.Grammar.Coordination (Compound(..), Coordinated, coordinatedItems)
import Domain.Grammar.Modifier
  ( Appositive(..)
  , AppositivePhrase
  , NounModifier(..)
  , PrepPhrase(..)
  , appositiveConjuncts
  , nominalConjuncts
  , nominalShared
  )
import Domain.Grammar.Relative (relativeClauseOf)
import Domain.Grammar.RelativePlace (indexPath)
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier

excessAdverbs ∷ Int → Sentence → Array { alternative ∷ Int, path ∷ String }
excessAdverbs alternative (SimpleSentence clause) = map atPath
  (clausePaths clause)
  where
  atPath path = { alternative, path }

clausePaths ∷ Clause → Array String
clausePaths clause = under "subject" (nominalPaths clause.subject)
  <> under "predicate" (predicatePaths clause.predicate)

nominalPaths ∷ Nominal → Array String
nominalPaths nominal = compoundPaths nounPaths (nominalConjuncts nominal)
  <> indexed "shared" nounModifierPaths (nominalShared nominal)

nounPaths ∷ NounPhrase → Array String
nounPaths noun = indexed "modifiers" nounModifierPaths noun.modifiers
  <> optional "appositive" appositivePaths noun.appositive

nounModifierPaths ∷ NounModifier → Array String
nounModifierPaths modifier = case modifier of
  Prepositional phrase → under "phrase" (phrasePaths phrase)
  Coordinate joined → under "coordinated" (joinedPaths nounModifierPaths joined)
  RelativeClause relative → relativePaths relative
  _ → []
  where
  relativePaths relative = under "relativeClause"
    (clausePaths (relativeClauseOf relative))

phrasePaths ∷ PrepPhrase → Array String
phrasePaths (PrepPhrase phrase) = own <> under "object"
  (nominalPaths phrase.object)
  where
  own = if Array.length phrase.phraseModifiers > 1 then [ "" ] else []

appositivePaths ∷ Appositive → Array String
appositivePaths appositive = case appositive of
  SimpleAppositive noun → appositiveNounPaths noun
  CompoundAppositive compound → compoundPathsOf compound
  where
  compoundPathsOf compound =
    indexed "conjuncts" appositiveNounPaths
      (NonEmptyArray.toArray (appositiveConjuncts compound))
      <> indexed "shared" nounModifierPaths compound.shared

appositiveNounPaths ∷ AppositivePhrase → Array String
appositiveNounPaths noun = indexed "modifiers" nounModifierPaths noun.modifiers

predicatePaths ∷ Predicate → Array String
predicatePaths predicate =
  compoundPaths partPaths (predicateComplementedParts predicate)
    <> optional "sharedObject" nominalPaths (predicateSharedObject predicate)
    <> optional "sharedComplement" attributePaths
      (predicateSharedComplement predicate)
    <> indexed "shared" verbModifierPaths (predicateShared predicate)

partPaths ∷ ComplementedPart → Array String
partPaths part =
  under "verb" (indexed "modifiers" verbModifierPaths part.verb.modifiers)
    <> optional "directObject" nominalPaths part.directObject
    <> maybe [] complementPaths part.complement

verbModifierPaths ∷ VerbModifier → Array String
verbModifierPaths modifier = case modifier of
  VerbModifier.Prepositional phrase → under "phrase" (phrasePaths phrase)
  VerbModifier.Coordinate joined →
    under "coordinated" (joinedPaths verbModifierPaths joined)
  _ → []

complementPaths ∷ Complement → Array String
complementPaths complement = case complement of
  Subjective attributes → under "subjectiveComplement"
    (attributePaths attributes)
  Objective attributes → under "objectiveComplement" (attributePaths attributes)

attributePaths ∷ Compound Attribute → Array String
attributePaths attributes = compoundPaths paths attributes
  where
  paths (NounAttribute noun) = nounPaths noun
  paths (AdjectiveAttribute _) = []

compoundPaths ∷ ∀ a. (a → Array String) → Compound a → Array String
compoundPaths paths compound = case compound of
  Single item → paths item
  Coordinated joined → joinedPaths paths joined

joinedPaths ∷ ∀ a. (a → Array String) → Coordinated a → Array String
joinedPaths paths joined = indexed "conjuncts" paths
  (NonEmptyArray.toArray (coordinatedItems joined))

indexed ∷ ∀ a. String → (a → Array String) → Array a → Array String
indexed name paths items = Array.concat (Array.mapWithIndex at items)
  where
  at index item = under (indexPath name index) (paths item)

optional ∷ ∀ a. String → (a → Array String) → Maybe a → Array String
optional name paths = maybe [] (under name <<< paths)

under ∷ String → Array String → Array String
under name = map prefixed
  where
  prefixed path
    | path == "" = name
    | otherwise = name <> "." <> path
