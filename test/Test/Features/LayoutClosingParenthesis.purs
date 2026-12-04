-- | Where a compound appositive's ")" stands when something on its
-- | conjuncts reaches past their lines (P2-T05b, the owner's session
-- | ruling R1): it moves right until its curve clears every label and
-- | stroke of the appositive by the usual margin, so that it never
-- | crosses words; with the fixtures' settings and the fixed metric.
-- |
-- | - a phrase on a conjunct, the review's "oak of France" and "elm",
-- |   whose object "France" stood under ")";
-- | - a long adjective, "wwwwwwwwwwww", on the upper conjunct, whose
-- |   slanted words reached past the lines' ends.
-- |
-- | Both stand on a direct object, where the fork does not close; on a
-- | subject the closing apex already stands past such words.
-- |
-- | Each drawing has no bounds or clearance fault, curves included, and
-- | exactly two curves.
module Test.Features.LayoutClosingParenthesis
  ( layoutClosingParenthesisSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier (Appositive, AppositivePhrase)
import Domain.Primitive (Drawing, Primitive(..))
import Test.Analyses (adjective, analysisOf, clauseOf, phrase, verb)
import Test.AppositiveAnalyses (bare, compoundOf, withCompound)
import Test.Compounds (conjunction)
import Test.Deferred (deferred)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.LayoutFixtures (drawn, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.PhraseAnalyses (onNoun, prepPhrase)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutClosingParenthesisSpec ∷ Spec Unit
layoutClosingParenthesisSpec =
  describe "Features.Layout, a compound appositive's \")\" clears its words"
    do
      it "clears a phrase's object on a conjunct, \"oak of France\""
        $ deferred \_ →
            problemsOf (onObject "oak of France and elm" oakAndElm)
              `shouldEqual` pure []
      it "clears a long adjective on the upper conjunct of an object"
        $ deferred \_ →
            problemsOf (onObject longWords longAndShort)
              `shouldEqual` pure []
  where
  longWords = "wwwwwwwwwwww a and b"

-- | "oak of France" and "elm".
oakAndElm ∷ Appositive
oakAndElm = compoundOf oakOfFrance
  (NonEmptyArray.singleton (conjunction "and" (bare "elm")))
  []
  where
  oakOfFrance ∷ AppositivePhrase
  oakOfFrance =
    { head: Head.Noun "oak"
    , modifiers: [ onNoun (prepPhrase "of" (phrase "France" [])) ]
    }

-- | "a", carrying "wwwwwwwwwwww", and "b".
longAndShort ∷ Appositive
longAndShort = compoundOf long
  (NonEmptyArray.singleton (conjunction "and" (bare "b")))
  []
  where
  long ∷ AppositivePhrase
  long = { head: Head.Noun "a", modifiers: [ adjective "wwwwwwwwwwww" ] }

-- | The appositive, whose words are given, on a direct object, "trees".
onObject ∷ String → Appositive → Analysis
onObject words appositive = analysisOf ("Love plants trees " <> words <> ".")
  []
  ( clauseOf (phrase "Love" []) (verb "plants" [])
      (Just (withCompound appositive (phrase "trees" [])))
      []
  )

-- | Each drawing's bounds and clearance faults, and a count of curves
-- | other than two.
problemsOf ∷ Analysis → Either String (Array String)
problemsOf analysis = Array.concatMap problems <$> drawn fixtureSettings
  analysis
  where
  problems drawing = boundsFaults referenceMetrics drawing
    <> clearanceFaults referenceMetrics fixtureSettings.textGap drawing
    <> curvesOtherThanTwo drawing

curvesOtherThanTwo ∷ Drawing → Array String
curvesOtherThanTwo drawing = Array.filter (_ /= "2 curves")
  [ show (Array.length (Array.filter isCurve drawing.primitives))
      <> " curves"
  ]
  where
  isCurve primitive = case primitive of
    CurvePrimitive _ → true
    _ → false
