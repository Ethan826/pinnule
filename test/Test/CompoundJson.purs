-- | JSON text of compound analyses for the format's tests: a one-clause
-- | document, a nominal's `conjuncts` form, a noun phrase and a verb.
module Test.CompoundJson
  ( documentOf
  , compound
  , nounJson
  , partJson
  , verbOnly
  ) where

import Prelude

import Data.String (joinWith)

-- | A one-clause document of the sentence "Compounds are tested.", with
-- | the subject and predicate given as JSON text.
documentOf ∷ String → String → String
documentOf subject predicate =
  "{ \"format\": 2, \"sentence\": \"Compounds are tested.\", "
    <> "\"alternatives\": [ { \"subject\": "
    <> subject
    <> ", \"predicate\": "
    <> predicate
    <> " } ] }"

-- | A nominal of the conjuncts given and the joiners' JSON text.
compound ∷ Array String → String → String
compound conjuncts joiners = "{ \"conjuncts\": [ "
  <> joinWith ", " conjuncts
  <> " ], \"joiners\": "
  <> joiners
  <> " }"

nounJson ∷ String → String
nounJson word = "{ \"head\": { \"noun\": \"" <> word <> "\" } }"

partJson ∷ String → String
partJson word = "{ \"verb\": { \"words\": [ \"" <> word <> "\" ] } }"

verbOnly ∷ String → String
verbOnly word = "{ \"verb\": { \"words\": [ \"" <> word <> "\" ] } }"
