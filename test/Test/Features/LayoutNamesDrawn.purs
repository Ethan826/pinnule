-- | Names drawn and measured as one label (P2-T05 ruling 1; P2-T05b
-- | ruling 8, the follow-ups of P2-T05): C10 and C21 write "St. Helena"
-- | and "St. Paul" as one label each, never their words apart; and a
-- | recording metric sees one advance asked for the joined name and none
-- | for its separate words, so that a layout measuring the words apart
-- | and drawing them joined is caught.
module Test.Features.LayoutNamesDrawn (layoutNamesDrawnSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing, Primitive(..))
import Effect.Class (liftEffect)
import Test.Analyses (analysisOf, clauseOf, verb)
import Test.Deferred (deferred)
import Test.Features.LayoutAppositiveMeasured (countedFor, recorded)
import Test.LayoutFixtures (drawn, fixtureSettings)
import Test.NameAnalyses (bodyOfNapoleon, name, stPaulTheApostle)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutNamesDrawnSpec ∷ Spec Unit
layoutNamesDrawnSpec = describe "Features.Layout, a name as one label" do
  it "draws C10's \"St. Helena\" as one label, not its words apart"
    $ deferred \_ →
        labelsFor [ "St. Helena", "St.", "Helena" ] bodyOfNapoleon
          `shouldEqual` pure [ true, false, false ]
  it "draws C21's \"St. Paul\" as one label, not its words apart"
    $ deferred \_ →
        labelsFor [ "St. Paul", "St.", "Paul" ] stPaulTheApostle
          `shouldEqual` pure [ true, false, false ]
  it "asks the advance of the joined name once, and of its words never" do
    record ← liftEffect (recorded stPaulRan)
    countedFor [ "St. Paul", "St.", "Paul" ] record
      `shouldEqual` { outcome: "drawn", counts: [ 1, 0, 0 ] }
  where
  stPaulRan = analysisOf "St. Paul ran." []
    (clauseOf (name "St." [ "Paul" ] []) (verb "ran" []) Nothing [])

-- | For each text, whether the analysis's drawing writes it as a label,
-- | with the fixed metric.
labelsFor ∷ Array String → Analysis → Either String (Array Boolean)
labelsFor texts analysis = labeledIn <$> drawn fixtureSettings analysis
  where
  labeledIn drawings = map (writtenIn drawings) texts
  writtenIn drawings text = Array.any (writes text) drawings

writes ∷ String → Drawing → Boolean
writes text drawing = Array.any isText drawing.primitives
  where
  isText primitive = case primitive of
    LabelPrimitive label → label.text == text
    _ → false
