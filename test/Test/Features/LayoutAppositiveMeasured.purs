-- | How often a slot with an appositive measures its noun's group (P2-T05
-- | review round 2, F1): the path is chosen before anything is measured,
-- | so the noun's words, its modifiers and a phrase under it are each
-- | measured no more often with the appositive than without it, and a
-- | slot with none runs the base path alone. Without it, the subject is
-- | measured once more for the close line beside its divider (G4c),
-- | which a slot with an appositive never takes. Drawn with the fixed
-- | metric, each text its advance is asked for recorded.
module Test.Features.LayoutAppositiveMeasured
  ( layoutAppositiveMeasuredSpec
  , recorded
  , countedFor
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either)
import Data.Foldable (traverse_)
import Data.Maybe (Maybe(..), maybe)
import Data.Traversable (traverse)
import Data.Variant (Variant)
import Domain.Geometry (fromInt)
import Domain.Grammar (Analysis, NounPhrase)
import Domain.Grammar.Head as Head
import Domain.TextMetrics (TextMetrics)
import Effect (Effect)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style, StyleErrors, mkStyle, settingsAt)
import Features.Notation (diagrams)
import Test.Analyses
  ( adjective
  , analysisOf
  , clauseOf
  , phrase
  , validated
  , verb
  )
import Test.LayoutFixtures (laidOut)
import Test.Metrics (referenceMetrics)
import Test.NameAnalyses (withAppositive)
import Test.PhraseAnalyses (onNoun, prepPhrase)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | The drawing's outcome, and every text measured for it, in order.
type Recorded = { outcome ∷ String, texts ∷ Array String }

foreign import measuredTextsImpl
  ∷ ((String → String) → String) → Effect Recorded

layoutAppositiveMeasuredSpec ∷ Spec Unit
layoutAppositiveMeasuredSpec =
  describe "Features.Layout, a noun's group measured beside an appositive"
    do
      -- Without the appositive, the subject is measured a second time
      -- for the close line beside the divider (G4c); with it, the close
      -- line does not apply and the noun's group is measured once.
      it "measures \"Old John\" no more often with \"teacher\" than without"
        do
          counted ← liftEffect
            (traverse countsOf [ oldJohn, oldJohnTeacher ])
          sameAndDrawn counted `shouldEqual` { same: false, drawn: true }
          map _.counts counted `shouldEqual` [ [ 2, 2, 1 ], [ 1, 1, 1 ] ]
      it
        "lays out the phrase of \"John of Rome\" no more often with \"teacher\""
        do
          counted ← liftEffect
            (traverse countsOf [ johnOfRome, johnOfRomeTeacher ])
          sameAndDrawn counted `shouldEqual` { same: false, drawn: true }
          -- "Rome", the phrase's object, is measured three times with
          -- "teacher"; before the fix, the phrase was laid out twice with
          -- "teacher". Without it the close line measures the subject
          -- again.
          map _.counts counted
            `shouldEqual` [ [ 2, 2, 6, 1 ], [ 1, 1, 3, 1 ] ]
  where
  nounWords = [ "Old", "John", "ran" ]
  phraseWords = [ "John", "of", "Rome", "ran" ]
  countsOf example = countedFor example.words <$> recorded example.analysis
  oldJohn =
    { analysis: johnRan (phrase "John" [ adjective "Old" ]) "Old John"
    , words: nounWords
    }
  oldJohnTeacher = oldJohn
    { analysis = johnRan (taught (phrase "John" [ adjective "Old" ]))
        "Old John, teacher,"
    }
  johnOfRome = { analysis: johnRan ofRome "John of Rome", words: phraseWords }
  johnOfRomeTeacher = johnOfRome
    { analysis = johnRan (taught ofRome) "John of Rome, teacher," }
  ofRome = phrase "John" [ onNoun (prepPhrase "of" (phrase "Rome" [])) ]
  taught = withAppositive { head: Head.Noun "teacher", modifiers: [] }

-- | Whether every drawing measured each word as often as the first, and
-- | whether each was drawn.
sameAndDrawn
  ∷ Array { outcome ∷ String, counts ∷ Array Int }
  → { same ∷ Boolean, drawn ∷ Boolean }
sameAndDrawn counted =
  { same: Array.all (eq first) (map _.counts counted)
  , drawn: Array.all (eq "drawn" <<< _.outcome) counted
  }
  where
  first = maybe [] _.counts (Array.head counted)

-- | The outcome, and how many times each word given was measured alone.
countedFor
  ∷ Array String → Recorded → { outcome ∷ String, counts ∷ Array Int }
countedFor words record =
  { outcome: record.outcome, counts: map timesMeasured words }
  where
  timesMeasured word = Array.length (Array.filter (eq word) record.texts)

-- | The analysis drawn with the fixed metric at 1600, each text measured
-- | recorded.
recorded ∷ Analysis → Effect Recorded
recorded analysis = measuredTextsImpl drawnRecording
  where
  drawnRecording record = drawnWith (recordingWith record) analysis
  recordingWith record = referenceMetrics
    { advance = referenceMetrics.advance <<< record }

-- | "drawn", or why the analysis could not be drawn.
drawnWith ∷ TextMetrics → Analysis → String
drawnWith metrics analysis = either identity (const "drawn") do
  style ← lmap show styled
  valid ← lmap show (validated analysis)
  traverse_ (laidOut style) (NonEmptyArray.toArray (diagrams valid))
  where
  styled ∷ Either (Variant (StyleErrors ())) Style
  styled = mkStyle metrics (settingsAt (fromInt 1600))

-- | The subject given, written as given, then "ran.".
johnRan ∷ NounPhrase → String → Analysis
johnRan subject written = analysisOf (written <> " ran.") []
  (clauseOf subject (verb "ran" []) Nothing [])
