-- | Decoding an analysis from JSON v2 (P2-T01 rulings 1 and 2): the
-- | format mirrors the grammar tree, a word's category is its key, and an
-- | empty field may be left out, written empty or written null.
module Test.Format.Analysis (analysisSpec) where

import Prelude

import Data.Either (Either(..))
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier as Modifier
import Test.Analyses
  ( adjective
  , adverb
  , analysisOf
  , clauseOf
  , clearThinking
  , coldRain
  , loveConquers
  , phrase
  , verb
  )
import Test.AnalysisJson
  ( clearThinkingJson
  , coldRainJson
  , loveConquersAllJson
  , loveConquersJson
  , loveConquersWith
  , modifier
  )
import Test.Deferred (deferred)
import Test.Format.AnalysisCompoundStructure (analysisCompoundStructureSpec)
import Test.Format.AnalysisCompounds (analysisCompoundsSpec)
import Test.Format.AnalysisCoordinatedModifiers
  ( analysisCoordinatedModifiersSpec
  )
import Test.Format.AnalysisFailures (analysisFailuresSpec)
import Test.Format.AnalysisModifiers (analysisModifiersSpec)
import Test.Format.AnalysisOutcome (decodedAnalysis)
import Test.Format.AnalysisPhrases (analysisPhrasesSpec)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

analysisSpec ∷ Spec Unit
analysisSpec = describe "Format.Analysis" do
  it "decodes each reference sentence to the analysis built by hand"
    (deferred decodesReferenceSentences)
  it "decodes the owner's example, the verb's adverb under its key"
    $ deferred \_ →
        decodedAnalysis leavesFallJson `shouldEqual` Right leavesFall
  it "reads a noun's modifiers left out, empty or null as none"
    $ deferred \_ →
        for_ [ "", ", \"modifiers\": []", ", \"modifiers\": null" ] \spelling →
          decodedAnalysis (loveConquersWith _ { subject = loveWith spelling })
            `shouldEqual` Right loveConquers
  it "reads a verb's modifiers left out, empty or null as none"
    $ deferred \_ →
        for_ [ "", ", \"modifiers\": []", ", \"modifiers\": null" ] \spelling →
          decodedAnalysis (loveConquersWith _ { verb = conquersWith spelling })
            `shouldEqual` Right loveConquers
  it "reads a direct object left out or null as none" $ deferred \_ →
    for_ [ "", ", \"directObject\": null" ] \spelling →
      decodedAnalysis (loveConquersWith _ { object = spelling })
        `shouldEqual` Right loveConquers
  it "tells the spellings of none from a modifier and an object"
    (deferred tellsNoneApart)
  analysisFailuresSpec
  analysisModifiersSpec
  analysisPhrasesSpec
  analysisCompoundsSpec
  analysisCompoundStructureSpec
  analysisCoordinatedModifiersSpec
  where
  decodesReferenceSentences _ = do
    decodedAnalysis loveConquersJson `shouldEqual` Right loveConquers
    decodedAnalysis clearThinkingJson `shouldEqual` Right clearThinking
    decodedAnalysis coldRainJson `shouldEqual` Right coldRain
    decodedAnalysis loveConquersAllJson `shouldEqual` Right loveConquersAll
  tellsNoneApart _ = do
    decodedAnalysis (loveConquersWith _ { subject = loveWith trueLove })
      `shouldEqual` Right trueLoveConquers
    decodedAnalysis (loveConquersWith _ { verb = conquersWith atLast })
      `shouldEqual` Right loveConquersAtLast
    decodedAnalysis (loveConquersWith _ { object = allObject })
      `shouldEqual` Right loveConquersAllObject
  loveWith rest = "{ \"head\": { \"noun\": \"Love\" }" <> rest <> " }"
  conquersWith rest = "{ \"words\": [ \"conquers\" ]" <> rest <> " }"
  trueLove = ", \"modifiers\": [ " <> modifier "true" "adjective" <> " ]"
  atLast = ", \"modifiers\": [ " <> modifier "last" "adverb" <> " ]"
  allObject = ", \"directObject\": { \"head\": { \"pronoun\": \"all\" } }"

-- | "Love conquers all.", each way `loveConquersAllJson` writes it.
loveConquersAll ∷ Analysis
loveConquersAll = analysisOf "Love conquers all."
  [ clauseOf (phrase "Love" []) (verb "conquers" []) Nothing
      [ adverb "all" ]
  ]
  ( clauseOf (phrase "Love" []) (verb "conquers" [])
      (Just { head: Head.Pronoun "all", modifiers: [], appositive: Nothing })
      []
  )

-- | The owner's example of P2-T01 ruling 1, as the ruling writes it.
leavesFallJson ∷ String
leavesFallJson =
  """{
  "format": 2,
  "sentence": "The leaves fall quietly.",
  "alternatives": [{
    "subject": { "head": { "noun": "leaves" },
                 "modifiers": [{ "article": "The" }] },
    "predicate": { "verb": { "words": ["fall"],
                             "modifiers": [{ "adverb": "quietly" }] } }
  }]
}"""

leavesFall ∷ Analysis
leavesFall = analysisOf "The leaves fall quietly." []
  ( clauseOf (phrase "leaves" [ Modifier.Article "The" ]) (verb "fall" [])
      Nothing
      [ adverb "quietly" ]
  )

trueLoveConquers ∷ Analysis
trueLoveConquers = analysisOf "Love conquers." []
  ( clauseOf (phrase "Love" [ adjective "true" ])
      (verb "conquers" [])
      Nothing
      []
  )

loveConquersAtLast ∷ Analysis
loveConquersAtLast = analysisOf "Love conquers." []
  ( clauseOf (phrase "Love" []) (verb "conquers" []) Nothing
      [ adverb "last" ]
  )

loveConquersAllObject ∷ Analysis
loveConquersAllObject = analysisOf "Love conquers." []
  ( clauseOf (phrase "Love" []) (verb "conquers" [])
      (Just { head: Head.Pronoun "all", modifiers: [], appositive: Nothing })
      []
  )
