-- | Documents with relative clauses for the decoding tests (P3-T02b
-- | rulings 2 and 3): reference rows, each refusal's case, and nearby
-- | accepted ones.
module Test.RelativeJson
  ( d08
  , d15
  , d16
  , ds07
  , twoOnMan
  , twoOnManMalformed
  , joined
  , onAppositive
  , wordInAppositive
  , wordInPossessive
  , onCompound
  , noRelative
  , twoRelatives
  , outside
  , understoodYou
  , understoodNoAntecedent
  , twoAntecedents
  ) where

import Prelude

document ∷ String → String → String
document sentence alternative = "{\"format\":2,\"sentence\":"
  <> show sentence
  <> ",\"alternatives\":["
  <> alternative
  <> "]}"

-- | A clause of the subject and the verb given, with no object.
clause ∷ String → String → String
clause subjectJson verb = "{\"subject\":" <> subjectJson
  <> ",\"predicate\":{\"verb\":{\"words\":[\""
  <> verb
  <> "\"]}}}"

relativeOn ∷ String → String
relativeOn clauseJson = "{\"relativeClause\":" <> clauseJson <> "}"

whoLives ∷ String
whoLives = clause "{\"head\":{\"relative\":\"who\"}}" "lives"

-- | A noun "Dogs" with the one modifier given, as a subject.
dogsWith ∷ String → String
dogsWith modifier = "{\"head\":{\"noun\":\"Dogs\"},\"modifiers\":["
  <> modifier
  <> "]}"

d08 ∷ String
d08 = document "They that touch pitch will be defiled."
  """{"subject":{"head":{"pronoun":"They"},"modifiers":[{"relativeClause":
  {"subject":{"head":{"relative":"that"}},"predicate":{"verb":{"words":
  ["touch"]},"directObject":{"head":{"noun":"pitch"}}}}}]},"predicate":
  {"verb":{"words":["will","be","defiled"]}}}"""

d15 ∷ String
d15 = document "Socrates was one of the greatest sages the world ever saw."
  """{"subject":{"head":{"name":["Socrates"]}},"predicate":{"verb":{"words":
  ["was"]},"subjectiveComplement":{"head":{"pronoun":"one"},"modifiers":[
  {"phrase":{"preposition":"of","object":{"head":{"noun":"sages"},
  "modifiers":[{"article":"the"},{"adjective":"greatest"},{"relativeClause":
  {"subject":{"head":{"noun":"world"},"modifiers":[{"article":"the"}]},
  "predicate":{"verb":{"words":["saw"],"modifiers":[{"adverb":"ever"}]},
  "directObject":{"head":{"understood":{"relative":"that"}}}}}}]}}}]}}}"""

d16 ∷ String
d16 = document "He did what was right."
  """{"subject":{"head":{"pronoun":"He"}},"predicate":{"verb":{"words":
  ["did"]},"directObject":{"head":{"understood":{"noun":"thing"}},
  "modifiers":[{"relativeClause":{"subject":{"head":{"relative":"what"}},
  "predicate":{"verb":{"words":["was"]},"subjectiveComplement":{"adjective":
  "right"}}}}]}}}"""

ds07 ∷ String
ds07 = document "The dog that bit the man that owns the farm ran away."
  """{"subject":{"head":{"noun":"dog"},"modifiers":[{"article":"The"},
  {"relativeClause":{"subject":{"head":{"relative":"that"}},"predicate":
  {"verb":{"words":["bit"]},"directObject":{"head":{"noun":"man"},
  "modifiers":[{"article":"the"},{"relativeClause":{"subject":{"head":
  {"relative":"that"}},"predicate":{"verb":{"words":["owns"]},
  "directObject":{"head":{"noun":"farm"},"modifiers":[{"article":"the"}]
  }}}}]}}}}]},"predicate":{"verb":{"words":["ran"],"modifiers":[{"adverb":
  "away"}]}}}"""

-- | The refusal fixture: "I know the man that I met who lives here."
twoOnMan ∷ String
twoOnMan = document "I know the man that I met who lives here."
  (iKnow "{\"article\":\"the\"},")

-- | The same, its first modifier malformed.
twoOnManMalformed ∷ String
twoOnManMalformed = document "I know the man that I met who lives here."
  (iKnow "{\"adverb\":\"x\"},")

iKnow ∷ String → String
iKnow first =
  """{"subject":{"head":{"pronoun":"I"}},"predicate":{"verb":
  {"words":["know"]},"directObject":{"head":{"noun":"man"},"modifiers":["""
    <> first
    <> relativeOn
      """{"subject":{"head":{"pronoun":"I"}},"predicate":{"verb":{"words":
    ["met"]},"directObject":{"head":{"relative":"that"}}}}"""
    <> ","
    <> relativeOn
      """{"subject":{"head":{"relative":"who"}},"predicate":{"verb":{"words":
    ["lives"],"modifiers":[{"adverb":"here"}]}}}"""
    <> "]}}}"

joined ∷ String
joined = document "Big and who lives dogs bark."
  ( clause
      ( "{\"head\":{\"noun\":\"dogs\"},\"modifiers\":[{\"coordinated\":"
          <> "{\"conjuncts\":[{\"adjective\":\"Big\"},"
          <> relativeOn whoLives
          <> "],\"joiners\":[{\"conjunction\":\"and\"}]}}]}"
      )
      "bark"
  )

onAppositive ∷ String
onAppositive = document "I, a man who lives, bark."
  ( clause
      ( "{\"head\":{\"pronoun\":\"I\"},\"appositive\":{\"head\":"
          <> "{\"noun\":\"man\"},\"modifiers\":["
          <> relativeOn whoLives
          <> "]}}"
      )
      "bark"
  )

wordInAppositive ∷ String
wordInAppositive = document "Dogs that I, who, saw bark."
  ( clause
      ( dogsWith
          ( relativeOn
              ( clause
                  ( "{\"head\":{\"pronoun\":\"I\"},\"appositive\":{\"head\":"
                      <> "{\"relative\":\"who\"}}}"
                  )
                  "saw"
              )
          )
      )
      "bark"
  )

wordInPossessive ∷ String
wordInPossessive = document "Dogs whose cat saw bark."
  (clause (dogsWith (relativeOn (clause whoseCat "saw"))) "bark")
  where
  whoseCat = "{\"head\":{\"noun\":\"cat\"},\"modifiers\":[{\"possessive\":"
    <> "{\"head\":{\"relative\":\"whose\"}}}]}"

onCompound ∷ String
onCompound = document "Cats and dogs who live bark."
  ( clause
      ( "{\"conjuncts\":[{\"head\":{\"noun\":\"Cats\"}},{\"head\":"
          <> "{\"noun\":\"dogs\"}}],\"joiners\":[{\"conjunction\":\"and\"}],"
          <> "\"shared\":["
          <> relativeOn whoLives
          <> "]}"
      )
      "bark"
  )

noRelative ∷ String
noRelative = document "Dogs I saw bark."
  ( clause
      (dogsWith (relativeOn (clause "{\"head\":{\"pronoun\":\"I\"}}" "saw")))
      "bark"
  )

twoRelatives ∷ String
twoRelatives = document "Dogs who saw bark."
  ( clause
      ( dogsWith
          ( relativeOn
              ( "{\"subject\":{\"head\":{\"relative\":\"who\"}},"
                  <> "\"predicate\":{\"verb\":{\"words\":[\"saw\"]},"
                  <> "\"directObject\":{\"head\":{\"understood\":"
                  <> "{\"relative\":\"that\"}}}}}"
              )
          )
      )
      "bark"
  )

outside ∷ String
outside = document "Who left."
  (clause "{\"head\":{\"relative\":\"Who\"}}" "left")

understoodYou ∷ String
understoodYou = document "Go."
  (clause "{\"head\":{\"understood\":{\"pronoun\":\"you\"}}}" "Go")

understoodNoAntecedent ∷ String
understoodNoAntecedent = document "Left."
  (clause "{\"head\":{\"understood\":{\"noun\":\"thing\"}}}" "Left")

twoAntecedents ∷ String
twoAntecedents = document "Men who wrote sat on chairs that broke."
  """{"subject":{"head":{"noun":"Men"},"modifiers":[{"relativeClause":
  {"subject":{"head":{"relative":"who"}},"predicate":{"verb":{"words":
  ["wrote"]}}}}]},"predicate":{"verb":{"words":["sat"],"modifiers":[
  {"phrase":{"preposition":"on","object":{"head":{"noun":"chairs"},
  "modifiers":[{"relativeClause":{"subject":{"head":{"relative":"that"}},
  "predicate":{"verb":{"words":["broke"]}}}}]}}}]}}}"""
