-- | Documents with relative possessives and relative adverbs for the
-- | decoding tests (P3-T02c rulings 2 and 3). Each but `outsideWhose`,
-- | `outsideWhere` and `outsidePossessive` puts its relative clause on the
-- | subject "Dogs" of "Dogs … bark.", so the clause stands at
-- | `clausePath`.
module Test.PossessiveAdverbJson
  ( clausePath
  , inClause
  , whoseOnObject
  , whoseOnObjectMalformed
  , whoseOnComplement
  , whoseOnNested
  , whoseOnShared
  , whoseInConjunct
  , whoseOnPartObject
  , whereOnPart
  , whereOnShared
  , whereJoined
  , whoseJoined
  , whereOnAdverb
  , whoseOnAdjective
  , whoseOnPreposition
  , whoseOnPossessive
  , possessiveWhose
  , outsidePossessive
  , outsideWhose
  , outsideWhere
  , whoseInAppositive
  , whoAndWhose
  , whoseAndWhere
  , whoWithNestedWhose
  , whereOnlyNested
  , whoAndWhereOnPart
  , capitalized
  ) where

import Prelude

-- | Where the relative clause on "Dogs" stands.
clausePath ∷ String
clausePath = "alternatives[0].subject.modifiers[0].relativeClause"

document ∷ String → String → String
document sentence alternative = "{\"format\":2,\"sentence\":"
  <> show sentence
  <> ",\"alternatives\":["
  <> alternative
  <> "]}"

-- | "Dogs … bark.", the clause given on "Dogs"; the sentence names the
-- | clause's words too, so that validation can read them.
inClause ∷ String → String → String
inClause words clauseJson = document ("Dogs " <> words <> " bark.")
  ( "{\"subject\":{\"head\":{\"noun\":\"Dogs\"},\"modifiers\":"
      <> "[{\"relativeClause\":"
      <> clauseJson
      <> "}]},\"predicate\":{\"verb\":{\"words\":[\"bark\"]}}}"
  )

whoseOnObject ∷ String
whoseOnObject = inClause "I saw whose owner"
  """{"subject":{"head":{"pronoun":"I"}},"predicate":{"verb":{"words":
  ["saw"]},"directObject":{"head":{"noun":"owner"},"modifiers":
  [{"relative":"whose"}]}}}"""

whoseOnObjectMalformed ∷ String
whoseOnObjectMalformed = inClause "I saw whose owner"
  """{"subject":{"head":{"pronoun":"I"}},"predicate":{"verb":{"words":
  ["saw"]},"directObject":{"head":{"noun":"owner"},"modifiers":
  [{"relative":"whose"},{"adverb":"x"}]}}}"""

whoseOnComplement ∷ String
whoseOnComplement = inClause "I am whose owner"
  """{"subject":{"head":{"pronoun":"I"}},"predicate":{"verb":{"words":
  ["am"]},"subjectiveComplement":{"head":{"noun":"owner"},"modifiers":
  [{"relative":"whose"}]}}}"""

whoseOnNested ∷ String
whoseOnNested = inClause "a friend of whose owner called"
  """{"subject":{"head":{"noun":"friend"},"modifiers":[{"article":"a"},
  {"phrase":{"preposition":"of","object":{"head":{"noun":"owner"},
  "modifiers":[{"relative":"whose"}]}}}]},"predicate":{"verb":{"words":
  ["called"]}}}"""

whoseOnShared ∷ String
whoseOnShared = inClause "whose cat and dog called"
  """{"subject":{"conjuncts":[{"head":{"noun":"cat"}},{"head":{"noun":
  "dog"}}],"joiners":[{"conjunction":"and"}],"shared":[{"relative":"whose"}]},
  "predicate":{"verb":{"words":["called"]}}}"""

whoseInConjunct ∷ String
whoseInConjunct = inClause "whose cat and dog called"
  """{"subject":{"conjuncts":[{"head":{"noun":"cat"},"modifiers":
  [{"relative":"whose"}]},{"head":{"noun":"dog"}}],"joiners":
  [{"conjunction":"and"}]},"predicate":{"verb":{"words":["called"]}}}"""

whoseOnPartObject ∷ String
whoseOnPartObject = inClause "who saw whose owner and left"
  """{"subject":{"head":{"relative":"who"}},"predicate":{"conjuncts":
  [{"verb":{"words":["saw"]},"directObject":{"head":{"noun":"owner"},
  "modifiers":[{"relative":"whose"}]}},{"verb":{"words":["left"]}}],
  "joiners":[{"conjunction":"and"}]}}"""

whereOnPart ∷ String
whereOnPart = inClause "where I sat and slept"
  """{"subject":{"head":{"pronoun":"I"}},"predicate":{"conjuncts":
  [{"verb":{"words":["sat"],"modifiers":[{"relative":"where"}]}},
  {"verb":{"words":["slept"]}}],"joiners":[{"conjunction":"and"}]}}"""

whereOnShared ∷ String
whereOnShared = inClause "where I sat and slept"
  """{"subject":{"head":{"pronoun":"I"}},"predicate":{"conjuncts":
  [{"verb":{"words":["sat"]}},{"verb":{"words":["slept"]}}],"joiners":
  [{"conjunction":"and"}],"shared":[{"relative":"where"}]}}"""

whereJoined ∷ String
whereJoined = inClause "I slept where and well"
  """{"subject":{"head":{"pronoun":"I"}},"predicate":{"verb":{"words":
  ["slept"],"modifiers":[{"coordinated":{"conjuncts":[{"relative":
  "where"},{"adverb":"well"}],"joiners":[{"conjunction":"and"}]}}]}}}"""

whoseJoined ∷ String
whoseJoined = inClause "whose and old owner called"
  """{"subject":{"head":{"noun":"owner"},"modifiers":[{"coordinated":
  {"conjuncts":[{"relative":"whose"},{"adjective":"old"}],"joiners":
  [{"conjunction":"and"}]}}]},"predicate":{"verb":{"words":["called"]}}}"""

whereOnAdverb ∷ String
whereOnAdverb = inClause "who slept where well"
  """{"subject":{"head":{"relative":"who"}},"predicate":{"verb":{"words":
  ["slept"],"modifiers":[{"adverb":{"word":"well","modifiers":
  [{"relative":"where"}]}}]}}}"""

whoseOnAdjective ∷ String
whoseOnAdjective = inClause "who saw whose old owner"
  """{"subject":{"head":{"relative":"who"}},"predicate":{"verb":{"words":
  ["saw"]},"directObject":{"head":{"noun":"owner"},"modifiers":
  [{"adjective":{"word":"old","modifiers":[{"relative":"whose"}]}}]}}}"""

whoseOnPreposition ∷ String
whoseOnPreposition = inClause "who slept whose in it"
  """{"subject":{"head":{"relative":"who"}},"predicate":{"verb":{"words":
  ["slept"],"modifiers":[{"phrase":{"preposition":{"word":"in",
  "modifiers":[{"relative":"whose"}]},"object":{"head":{"pronoun":
  "it"}}}}]}}}"""

whoseOnPossessive ∷ String
whoseOnPossessive = inClause "who saw whose Ann's owner"
  """{"subject":{"head":{"relative":"who"}},"predicate":{"verb":{"words":
  ["saw"]},"directObject":{"head":{"noun":"owner"},"modifiers":
  [{"possessive":{"head":{"name":["Ann's"]},"modifiers":[{"relative":
  "whose"}]}}]}}}"""

possessiveWhose ∷ String
possessiveWhose = inClause "whose owner called"
  """{"subject":{"head":{"noun":"owner"},"modifiers":[{"possessive":
  {"head":{"relative":"whose"}}}]},"predicate":{"verb":{"words":
  ["called"]}}}"""

outsidePossessive ∷ String
outsidePossessive = document "Whose dogs bark."
  """{"subject":{"head":{"noun":"dogs"},"modifiers":[{"possessive":
  {"head":{"relative":"Whose"}}}]},"predicate":{"verb":{"words":
  ["bark"]}}}"""

outsideWhose ∷ String
outsideWhose = document "Whose dogs bark."
  """{"subject":{"head":{"noun":"dogs"},"modifiers":[{"relative":
  "Whose"}]},"predicate":{"verb":{"words":["bark"]}}}"""

outsideWhere ∷ String
outsideWhere = document "Dogs bark where."
  """{"subject":{"head":{"noun":"Dogs"}},"predicate":{"verb":{"words":
  ["bark"],"modifiers":[{"relative":"where"}]}}}"""

whoseInAppositive ∷ String
whoseInAppositive = inClause "Rex whose dog called"
  """{"subject":{"head":{"name":["Rex"]},"appositive":{"head":{"noun":
  "dog"},"modifiers":[{"relative":"whose"}]}},"predicate":{"verb":
  {"words":["called"]}}}"""

whoAndWhose ∷ String
whoAndWhose = inClause "who whose called"
  """{"subject":{"head":{"relative":"who"},"modifiers":[{"relative":
  "whose"}]},"predicate":{"verb":{"words":["called"]}}}"""

whoseAndWhere ∷ String
whoseAndWhere = inClause "whose owner sleeps where"
  """{"subject":{"head":{"noun":"owner"},"modifiers":[{"relative":
  "whose"}]},"predicate":{"verb":{"words":["sleeps"],"modifiers":
  [{"relative":"where"}]}}}"""

whoWithNestedWhose ∷ String
whoWithNestedWhose = inClause "who saw men whose dogs bit"
  """{"subject":{"head":{"relative":"who"}},"predicate":{"verb":{"words":
  ["saw"]},"directObject":{"head":{"noun":"men"},"modifiers":
  [{"relativeClause":{"subject":{"head":{"noun":"dogs"},"modifiers":
  [{"relative":"whose"}]},"predicate":{"verb":{"words":["bit"]}}}}]}}}"""

whereOnlyNested ∷ String
whereOnlyNested = inClause "I saw places where men slept"
  """{"subject":{"head":{"pronoun":"I"}},"predicate":{"verb":{"words":
  ["saw"]},"directObject":{"head":{"noun":"places"},"modifiers":
  [{"relativeClause":{"subject":{"head":{"noun":"men"}},"predicate":
  {"verb":{"words":["slept"],"modifiers":[{"relative":"where"}]}}}}]}}}"""

whoAndWhereOnPart ∷ String
whoAndWhereOnPart = inClause "who sat where and slept"
  """{"subject":{"head":{"relative":"who"}},"predicate":{"conjuncts":
  [{"verb":{"words":["sat"],"modifiers":[{"relative":"where"}]}},
  {"verb":{"words":["slept"]}}],"joiners":[{"conjunction":"and"}]}}"""

-- | "Whose" on the clause's subject and "WHERE" on its verb, each in a
-- | clause of its own.
capitalized ∷ { whose ∷ String, adverb ∷ String }
capitalized =
  { whose: inClause "Whose owner called"
      """{"subject":{"head":{"noun":"owner"},"modifiers":[{"relative":
      "Whose"}]},"predicate":{"verb":{"words":["called"]}}}"""
  , adverb: inClause "WHERE men sleep"
      """{"subject":{"head":{"noun":"men"}},"predicate":{"verb":{"words":
      ["sleep"],"modifiers":[{"relative":"WHERE"}]}}}"""
  }
