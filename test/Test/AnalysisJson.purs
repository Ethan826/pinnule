-- | The three reference sentences as JSON in T04 ruling 1's shape, written
-- | by hand, and "Love conquers." with any of its parts replaced.
module Test.AnalysisJson
  ( Parts
  , loveConquersJson
  , clearThinkingJson
  , coldRainJson
  , loveConquersAllJson
  , twoAlternativesJson
  , twoAlternativesOf
  , loveConquersWith
  ) where

import Prelude

import Data.String (joinWith)

-- | The JSON text of each part of "Love conquers.".
type Parts =
  { sentence ∷ String, subject ∷ String, verb ∷ String, object ∷ String }

loveConquersJson ∷ String
loveConquersJson = loveConquersWith identity

-- | "Love conquers." with the parts the function changes.
loveConquersWith ∷ (Parts → Parts) → String
loveConquersWith change = documentOf parts.sentence
  [ clauseOf parts.subject parts.verb parts.object ]
  where
  parts = change
    { sentence: "\"Love conquers.\""
    , subject: nounPhrase "Love" "noun" []
    , verb: "[ \"conquers\" ]"
    , object: "null"
    }

clearThinkingJson ∷ String
clearThinkingJson = documentOf "\"Clear thinking makes clear writing.\""
  [ clauseOf
      (nounPhrase "thinking" "noun" [ modifier "Clear" "adjective" ])
      "[ \"makes\" ]"
      (nounPhrase "writing" "noun" [ modifier "clear" "adjective" ])
  ]

-- | Ruling 1's example, as the ruling writes it.
coldRainJson ∷ String
coldRainJson =
  """{
  "sentence": "The cold November rain is falling.",
  "alternatives": [
    {
      "subject": {
        "head": { "word": "rain", "category": "noun" },
        "modifiers": [
          { "word": "The", "category": "article" },
          { "word": "cold", "category": "adjective" },
          { "word": "November", "category": "noun" }
        ]
      },
      "predicate": {
        "verb": ["is", "falling"],
        "modifiers": [],
        "directObject": null
      }
    }
  ]
}"""

-- | "Love conquers all." analysed two ways that draw differently: "all" as
-- | the direct object, then as an adverb on the verb.
loveConquersAllJson ∷ String
loveConquersAllJson =
  """{
  "sentence": "Love conquers all.",
  "alternatives": [
    {
      "subject": { "head": { "word": "Love", "category": "noun" },
                   "modifiers": [] },
      "predicate": {
        "verb": ["conquers"],
        "modifiers": [],
        "directObject": { "head": { "word": "all", "category": "pronoun" },
                          "modifiers": [] }
      }
    },
    {
      "subject": { "head": { "word": "Love", "category": "noun" },
                   "modifiers": [] },
      "predicate": {
        "verb": ["conquers"],
        "modifiers": [ { "word": "all", "category": "adverb" } ],
        "directObject": null
      }
    }
  ]
}"""

-- | "Love conquers." analysed twice, the same way.
twoAlternativesJson ∷ String
twoAlternativesJson = twoAlternativesOf "Love"

-- | "<subject> conquers." analysed twice, the same way.
twoAlternativesOf ∷ String → String
twoAlternativesOf subject = documentOf sentence [ clause, clause ]
  where
  sentence = "\"" <> subject <> " conquers.\""
  clause = clauseOf (nounPhrase subject "noun" []) "[ \"conquers\" ]" "null"

documentOf ∷ String → Array String → String
documentOf sentence alternatives = "{ \"sentence\": " <> sentence
  <> ", \"alternatives\": "
  <> listOf alternatives
  <> " }"

clauseOf ∷ String → String → String → String
clauseOf subject verb object = "{ \"subject\": " <> subject
  <> ", \"predicate\": { \"verb\": "
  <> verb
  <> ", \"modifiers\": [], \"directObject\": "
  <> object
  <> " } }"

nounPhrase ∷ String → String → Array String → String
nounPhrase word category modifiers = "{ \"head\": " <> modifier word category
  <> ", \"modifiers\": "
  <> listOf modifiers
  <> " }"

modifier ∷ String → String → String
modifier word category = "{ \"word\": \"" <> word <> "\", \"category\": \""
  <> category
  <> "\" }"

listOf ∷ Array String → String
listOf items = "[ " <> joinWith ", " items <> " ]"
