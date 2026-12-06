-- | Analyses for the comparison's tests (P2-T08 ruling 2), written as JSON
-- | with single quotes for double ones, and decoded.
module Test.Features.CompareJson
  ( json
  , document
  , compared
  , clauses
  , withSubject
  , withPredicate
  , modified
  , verbWith
  , compound
  , sharing
  , subjectPath
  , verbModifierPath
  ) where

import Prelude

import Data.Bifunctor (lmap)
import Data.Either (Either)
import Data.String (Pattern(..), Replacement(..), joinWith, replaceAll)
import Features.Compare (differences)
import Test.Format.AnalysisOutcome (decodedAnalysis)

-- | The text with each single quote made a double one.
json ∷ String → String
json = replaceAll (Pattern "'") (Replacement "\"")

-- | A document of the sentence and the alternatives, each written as JSON.
document ∷ String → Array String → String
document sentence alternatives = json
  ( "{'format': 2, 'sentence': " <> show sentence <> ", 'alternatives': ["
      <> joinWith ", " alternatives
      <> "]}"
  )

-- | The differences between two documents, or why one did not decode.
compared ∷ String → String → Either String (Array String)
compared reference candidate = ado
  referenceAnalysis ← decoded reference
  candidateAnalysis ← decoded candidate
  in
    differences
      { reference: referenceAnalysis, candidate: candidateAnalysis }
  where
  decoded text = lmap show (decodedAnalysis text)

-- | The differences between two one-alternative analyses of "S.".
clauses ∷ String → String → Either String (Array String)
clauses reference candidate =
  compared (document "S." [ reference ]) (document "S." [ candidate ])

-- | A clause of the subject and a predicate of the verb "v".
withSubject ∷ String → String
withSubject subject =
  "{'subject': " <> subject <> ", 'predicate': {'verb': {'words': ['v']}}}"

-- | A clause of the subject "s" and the predicate.
withPredicate ∷ String → String
withPredicate predicate =
  "{'subject': {'head': {'noun': 's'}}, 'predicate': " <> predicate <> "}"

-- | A noun "n" with the modifiers, written as a JSON list.
modified ∷ String → String
modified modifiers = "{'head': {'noun': 'n'}, 'modifiers': " <> modifiers
  <> "}"

-- | A verb "v" with the modifiers, written as a JSON list.
verbWith ∷ String → String
verbWith modifiers = "{'verb': {'words': ['v'], 'modifiers': " <> modifiers
  <> "}}"

-- | "and" between two nouns, with the correlative if any.
compound ∷ String → String
compound extra = "{'conjuncts': [{'head': {'noun': 'a'}}, "
  <> "{'head': {'noun': 'b'}}], 'joiners': [{'conjunction': 'and'}]"
  <> extra
  <> "}"

-- | Two verbs sharing the object.
sharing ∷ String → String
sharing object = "{'conjuncts': [{'verb': {'words': ['took']}}, "
  <> "{'verb': {'words': ['held']}}], 'joiners': [{'conjunction': 'and'}], "
  <> "'sharedObject': "
  <> object
  <> "}"

subjectPath ∷ String → String
subjectPath rest = "alternatives[0].subject" <> rest

verbModifierPath ∷ String → String
verbModifierPath rest = "alternatives[0].predicate.verb.modifiers[0]" <> rest
