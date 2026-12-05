-- | The round trip's fixed cases (P2-T06b ruling 4), beside the property:
-- | E05's shape, a complete enhanced graph that keeps an object its
-- | part's own; a shared and an own dependent in one group; and a
-- | coordination inside a phrase inside a conjunct; and a compound
-- | predicate whose parts have auxiliaries (review 1 F7). Each analysis, read
-- | from JSON v2, is printed and mapped back to exactly itself, its
-- | sentence's text included, so the printer's surface order is pinned as
-- | well as each word's attachment (review 3 F5).
module Test.Features.FromDependenciesRoundTripCases
  ( roundTripCasesSpec
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (bimap)
import Data.Either (Either(..))
import Domain.Grammar (Analysis, Sentence(..))
import Format.Analysis (decodeAnalysis)
import Test.Conllu.Expected (Expected(..))
import Test.Conllu.Printed (conllu)
import Test.Conllu.Printer (printedClause)
import Test.Conllu.Verdict (bridged, mismatches)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

roundTripCasesSpec ∷ Spec Unit
roundTripCasesSpec =
  describe "Features.FromDependencies, the round trip's fixed cases" do
    it "keeps an object its part's own in a complete graph (E05)"
      $ deferred \_ → roundTripOf ownObjectJson `shouldEqual` Right []
    it "keeps a shared and an own dependent apart in one group"
      $ deferred \_ → roundTripOf sharedAndOwnJson `shouldEqual` Right []
    it "reads a coordination inside a phrase inside a conjunct"
      $ deferred \_ → roundTripOf insidePhraseJson `shouldEqual` Right []
    it "keeps each predicate part's auxiliaries"
      $ deferred \_ → roundTripOf auxiliariesJson `shouldEqual` Right []

-- | How the document's analysis differs from its one reading printed and
-- | mapped back; or why it does not decode.
roundTripOf ∷ String → Either String (Array String)
roundTripOf json = bimap (const "does not decode") printedMismatches
  (decodeAnalysis json)

-- | How the analysis differs from its first reading printed and mapped
-- | back.
printedMismatches ∷ Analysis → Array String
printedMismatches analysis =
  mismatches (AnalysisExpected analysis) (bridged (conllu printed))
  where
  printed = case NonEmptyArray.head analysis.alternatives of
    SimpleSentence clause → printedClause clause

-- | "Students study and recite grammar", "grammar" "recite"'s own.
ownObjectJson ∷ String
ownObjectJson = "{ \"format\": 2, \"sentence\": "
  <> "\"Students study and recite grammar\", \"alternatives\": [ { "
  <> "\"subject\": { \"head\": { \"noun\": \"Students\" } }, "
  <> "\"predicate\": { \"conjuncts\": [ { \"verb\": { \"words\": "
  <> "[ \"study\" ] } }, { \"verb\": { \"words\": [ \"recite\" ] }, "
  <> "\"directObject\": { \"head\": { \"noun\": \"grammar\" } } } ], "
  <> "\"joiners\": [ { \"conjunction\": \"and\" } ] } } ] }"

-- | "old the young men and women waited": "old" shared, "the" and
-- | "young" the men's own, all before the first conjunct.
sharedAndOwnJson ∷ String
sharedAndOwnJson = "{ \"format\": 2, \"sentence\": "
  <> "\"old the young men and women waited\", \"alternatives\": [ { "
  <> "\"subject\": { \"conjuncts\": [ { \"head\": { \"noun\": \"men\" }, "
  <> "\"modifiers\": [ { \"article\": \"the\" }, "
  <> "{ \"adjective\": \"young\" } ] }, "
  <> "{ \"head\": { \"noun\": \"women\" } } ], "
  <> "\"joiners\": [ { \"conjunction\": \"and\" } ], "
  <> "\"shared\": [ { \"adjective\": \"old\" } ] }, "
  <> "\"predicate\": { \"verb\": { \"words\": [ \"waited\" ] } } } ] }"

-- | "cats with hats and coats and dogs sing": the phrase on "cats" lifts
-- | "with" over "hats and coats".
insidePhraseJson ∷ String
insidePhraseJson = "{ \"format\": 2, \"sentence\": "
  <> "\"cats with hats and coats and dogs sing\", \"alternatives\": [ { "
  <> "\"subject\": { \"conjuncts\": [ { \"head\": { \"noun\": \"cats\" }, "
  <> "\"modifiers\": [ { \"phrase\": { \"preposition\": \"with\", "
  <> "\"object\": { \"conjuncts\": [ { \"head\": { \"noun\": \"hats\" } }, "
  <> "{ \"head\": { \"noun\": \"coats\" } } ], "
  <> "\"joiners\": [ { \"conjunction\": \"and\" } ] } } } ] }, "
  <> "{ \"head\": { \"noun\": \"dogs\" } } ], "
  <> "\"joiners\": [ { \"conjunction\": \"and\" } ] }, "
  <> "\"predicate\": { \"verb\": { \"words\": [ \"sing\" ] } } } ] }"

-- | "Birds can sing and will dance": each part with its auxiliary.
auxiliariesJson ∷ String
auxiliariesJson = "{ \"format\": 2, \"sentence\": "
  <> "\"Birds can sing and will dance\", \"alternatives\": [ { "
  <> "\"subject\": { \"head\": { \"noun\": \"Birds\" } }, "
  <> "\"predicate\": { \"conjuncts\": [ { \"verb\": { \"words\": "
  <> "[ \"can\", \"sing\" ] } }, { \"verb\": { \"words\": "
  <> "[ \"will\", \"dance\" ] } } ], "
  <> "\"joiners\": [ { \"conjunction\": \"and\" } ] } } ] }"
