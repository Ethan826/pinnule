-- | Layout with metrics that cannot measure every word (T04 ruling 2):
-- | the failure is the capability's, passed on unchanged, never a guess.
module Test.Features.LayoutMeasure (layoutMeasureSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.String (Pattern(..), contains)
import Data.Variant (Variant, inj)
import Domain.Diagram (Diagram)
import Domain.TextMetrics (MeasureErrors, TextMetrics)
import Features.Layout (layout)
import Features.Layout.Failure (PlacementErrors)
import Features.Layout.Style (StyleErrors, mkStyle)
import Test.Deferred (deferred)
import Test.LayoutDiagrams (clause, slotOf)
import Test.LayoutFixtures (fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

-- | How many primitives the drawing has, or why there is none.
type Outcome =
  Either (Variant (MeasureErrors (PlacementErrors (StyleErrors ())))) Int

layoutMeasureSpec ∷ Spec Unit
layoutMeasureSpec = describe "Features.Layout, unmeasurable words" do
  it "draws when every word can be measured" $ deferred \_ →
    -- The baseline, "dog", the slant and "The", the divider, "barks".
    outcomeOf (clause (slotOf "dog" [ "The" ]) (slotOf "barks" []) [])
      `shouldEqual` Right 6
  it "refuses a slot's word the font cannot measure" $ deferred \_ →
    outcomeOf (clause (slotOf "dog" []) (slotOf "quits" []) [])
      `shouldEqual` unmeasurable "quits"
  it "refuses a slant's word the font cannot measure" $ deferred \_ →
    outcomeOf (clause (slotOf "dog" [ "quick" ]) (slotOf "barks" []) [])
      `shouldEqual` unmeasurable "quick"
  it "names the first such word in the clause's order" $ deferred \_ →
    outcomeOf (clause (slotOf "quail" []) (slotOf "quits" []) [])
      `shouldEqual` unmeasurable "quail"
  where
  unmeasurable word = Left
    ( inj (Proxy ∷ Proxy "unmeasurable")
        { character: "q", codePoint: 113, word }
    )

-- | The fixed metric, except that it cannot measure a "q".
withoutQ ∷ TextMetrics
withoutQ = referenceMetrics { advance = advance }
  where
  advance text
    | contains (Pattern "q") text = Left (missingQ text)
    | otherwise = referenceMetrics.advance text
  missingQ word = { character: "q", codePoint: 113, word }

outcomeOf ∷ Diagram → Outcome
outcomeOf diagram = do
  style ← mkStyle withoutQ fixtureSettings
  drawing ← layout style diagram
  pure (Array.length drawing.primitives)
