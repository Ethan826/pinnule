-- | The depth limit at a verb modifier's own path inside a relative
-- | clause (P3-T02b correction 5, F2): a relative clause's verb modifiers
-- | lie one level below its noun's modifier, as its subject's modifiers
-- | do. On the chain of `Test.Format.AnalysisRelativeDepth` whose last
-- | relative clause is a modifier 32 levels down, a verb's adverb, a
-- | verb's phrase and a coordinated predicate's shared adverb, each 33
-- | levels down, are refused unread at their own path with the existing
-- | message, once, as a noun's adjective there is; one level less, each
-- | decodes.
module Test.Format.AnalysisRelativeDepthVerb
  ( analysisRelativeDepthVerbSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Either (isRight)
import Data.Maybe (Maybe(..))
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (Outcome, decodedAnalysis, refused)
import Test.Format.AnalysisRelativeDepth
  ( clauseJson
  , linksTo
  , pathOf
  , sentence
  , who
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

analysisRelativeDepthVerbSpec ∷ Spec Unit
analysisRelativeDepthVerbSpec =
  describe "Format.Analysis, a chain ending in a verb modifier" do
    it "refuses a verb's adverb at 33, at its own path, once"
      $ deferred \_ →
          decodedAnalysis (endingIn adverbPredicate 32)
            `shouldEqual` tooDeep (verbModifierPath 32 ".verb.modifiers[0]")
    it "refuses a verb's phrase at 33, at its own path, once"
      $ deferred \_ →
          decodedAnalysis (endingIn phrasePredicate 32)
            `shouldEqual` tooDeep (verbModifierPath 32 ".verb.modifiers[0]")
    it "refuses a shared verb modifier at 33, at its own path, once"
      $ deferred \_ →
          decodedAnalysis (endingIn sharedPredicate 32)
            `shouldEqual` tooDeep (verbModifierPath 32 ".shared[0]")
    it "accepts each at 32, one level less" $ deferred \_ →
      map (isRight <<< decodedAnalysis <<< flip endingIn 31)
        [ adverbPredicate, phrasePredicate, sharedPredicate ]
        `shouldEqual` [ true, true, true ]

-- | The refusal of a modifier nested too deep, at the path, alone.
tooDeep ∷ String → Outcome
tooDeep path = refused
  { path
  , expected: "modifiers nested at most 32 deep"
  , found: "nested deeper than 32"
  }
  []

-- | A chain whose last relative clause, a modifier `levels` levels below
-- | the first, is "who …" with the predicate given, whose verb modifiers
-- | lie one level further down.
endingIn ∷ String → Int → String
endingIn predicate levels = "{\"format\":2,\"sentence\":"
  <> show sentence
  <> ",\"alternatives\":[{\"subject\":{\"head\":{\"noun\":\"Dogs\"},"
  <> "\"modifiers\":["
  <> chainEndingIn (Array.dropEnd 1 (linksTo levels))
  <> "]},\"predicate\":{\"verb\":{\"words\":[\"bark\"]}}}]}"
  where
  chainEndingIn links = case Array.uncons links of
    Nothing → lastClause
    Just { head, tail } → linkJson head.route (chainEndingIn tail)
  lastClause = relativeClauseJson
    ("{\"subject\":" <> who <> ",\"predicate\":" <> predicate <> "}")
  linkJson route inner = relativeClauseJson (clauseJson route inner)

-- | A relative clause as a noun's modifier, its clause's JSON given.
relativeClauseJson ∷ String → String
relativeClauseJson clause = "{\"relativeClause\":" <> clause <> "}"

-- | The path of a verb modifier of the last clause of `endingIn`'s chain,
-- | below its predicate.
verbModifierPath ∷ Int → String → String
verbModifierPath levels below = pathOf (linksTo levels)
  <> ".relativeClause.predicate"
  <> below

adverbPredicate ∷ String
adverbPredicate =
  "{\"verb\":{\"words\":[\"left\"],\"modifiers\":[{\"adverb\":\"early\"}]}}"

phrasePredicate ∷ String
phrasePredicate = "{\"verb\":{\"words\":[\"left\"],\"modifiers\":"
  <> "[{\"phrase\":{\"preposition\":\"at\","
  <> "\"object\":{\"head\":{\"noun\":\"noon\"}}}}]}}"

sharedPredicate ∷ String
sharedPredicate = "{\"conjuncts\":[{\"verb\":{\"words\":[\"came\"]}},"
  <> "{\"verb\":{\"words\":[\"left\"]}}],"
  <> "\"joiners\":[{\"conjunction\":\"and\"}],"
  <> "\"shared\":[{\"adverb\":\"early\"}]}"
