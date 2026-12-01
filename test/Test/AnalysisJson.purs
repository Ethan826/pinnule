-- | The three reference sentences as JSON v2 (P2-T01 ruling 1), written by
-- | hand, and "Love conquers." with any of its parts replaced.
module Test.AnalysisJson
  ( Parts
  , loveConquersJson
  , clearThinkingJson
  , coldRainJson
  , loveConquersAllJson
  , twoAlternativesJson
  , twoAlternativesOf
  , loveConquersWith
  , nounPhrase
  , modifier
  ) where

import Prelude

import Data.String (joinWith)

-- | The JSON text of each part of "Love conquers.": the document's
-- | fields before `alternatives`, the subject, the verb and the
-- | predicate's fields after the verb.
type Parts =
  { sentence ∷ String
  , subject ∷ String
  , verb ∷ String
  , object ∷ String
  }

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
    , verb: "{ \"words\": [ \"conquers\" ] }"
    , object: ""
    }

clearThinkingJson ∷ String
clearThinkingJson = documentOf "\"Clear thinking makes clear writing.\""
  [ clauseOf
      (nounPhrase "thinking" "noun" [ modifier "Clear" "adjective" ])
      "{ \"words\": [ \"makes\" ] }"
      ( ", \"directObject\": "
          <> nounPhrase "writing" "noun" [ modifier "clear" "adjective" ]
      )
  ]

-- | "The cold November rain is falling.", written out in full.
coldRainJson ∷ String
coldRainJson =
  """{
  "format": 2,
  "sentence": "The cold November rain is falling.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "rain" },
        "modifiers": [
          { "article": "The" },
          { "adjective": "cold" },
          { "noun": "November" }
        ]
      },
      "predicate": { "verb": { "words": ["is", "falling"] } }
    }
  ]
}"""

-- | "Love conquers all." analysed two ways that draw differently: "all" as
-- | the direct object, then as an adverb on the verb.
loveConquersAllJson ∷ String
loveConquersAllJson =
  """{
  "format": 2,
  "sentence": "Love conquers all.",
  "alternatives": [
    {
      "subject": { "head": { "noun": "Love" } },
      "predicate": {
        "verb": { "words": ["conquers"] },
        "directObject": { "head": { "pronoun": "all" } }
      }
    },
    {
      "subject": { "head": { "noun": "Love" } },
      "predicate": {
        "verb": { "words": ["conquers"],
                  "modifiers": [ { "adverb": "all" } ] }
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
  clause = clauseOf (nounPhrase subject "noun" [])
    "{ \"words\": [ \"conquers\" ] }"
    ""

-- | A noun phrase from its head, the head's category and its modifiers;
-- | with none, `modifiers` is left out.
nounPhrase ∷ String → String → Array String → String
nounPhrase head category modifiers = "{ \"head\": " <> modifier head category
  <> modifiersField modifiers
  <> " }"

-- | The `modifiers` field with its leading comma, left out when empty.
modifiersField ∷ Array String → String
modifiersField modifiers
  | modifiers == [] = ""
  | otherwise = modifiersListed modifiers

modifiersListed ∷ Array String → String
modifiersListed modifiers = ", \"modifiers\": " <> listOf modifiers

-- | A one-key category object: `{ "adjective": "cold" }`.
modifier ∷ String → String → String
modifier word category = "{ \"" <> category <> "\": \"" <> word <> "\" }"

documentOf ∷ String → Array String → String
documentOf sentence alternatives = "{ \"format\": 2, \"sentence\": "
  <> sentence
  <> ", \"alternatives\": "
  <> listOf alternatives
  <> " }"

-- | A clause from its subject, its verb, and the rest of its predicate's
-- | fields, written with their leading comma.
clauseOf ∷ String → String → String → String
clauseOf subject verb rest = "{ \"subject\": " <> subject
  <> ", \"predicate\": { \"verb\": "
  <> verb
  <> rest
  <> " } }"

listOf ∷ Array String → String
listOf items = "[ " <> joinWith ", " items <> " ]"
