-- | The generated property's own readers, held to must-fail cases
-- | (P3-T02c ruling 6; correction 4, F4): an input whose drawer returns
-- | no drawing is a fault, not a completed case, as is one drawn
-- | faultless that does not round-trip through JSON and the command's
-- | check (correction 5, F4); and the witness of an
-- | adverb and a phrase on a "where" verb needs both, each read from a
-- | drawing built by hand: a connector continued by a solid slant to its
-- | foot at (660, 1120), an adverb's slant leaving that level at x = 1000,
-- | and a phrase's, turning level at its corner, at x = 2000.
module Test.PossessiveAdverbWitness (possessiveAdverbWitnessSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe)
import Data.Traversable (sequence)
import Domain.Geometry (Point, fromInt)
import Domain.Primitive
  ( Drawing
  , Pattern(..)
  , Primitive(..)
  , Stroke
  , mkStroke
  )
import Test.Deferred (deferred)
import Test.Features.LayoutRelativesGenerated (faultsOfTagged, fixed)
import Test.Generators (at)
import Test.CoordinationLayout (checkedFixed)
import Test.LayoutFixtures (box, fixtureSettings)
import Test.PossessiveAdverbAnalyses (depotIsAPlace)
import Test.PossessiveAdverbExercised (exercises)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

possessiveAdverbWitnessSpec ∷ Spec Unit
possessiveAdverbWitnessSpec =
  describe "The generated relative clauses' readers (ruling 6)" do
    it "reports an input that draws nothing" $ deferred \_ →
      faultsOfTagged (fixed { draw = const (Right []) }) depot
        `shouldEqual` [ "where (" <> depotIsAPlace.sentence <> "): no drawing" ]
    it "passes the same input drawn" $ deferred \_ →
      faultsOfTagged fixed depot `shouldEqual` []
    it "reports an input drawn faultless that the command's check refuses"
      $ deferred \_ →
          Array.null
            ( faultsOfTagged
                ( fixed
                    { draw = const (checkedFixed fixtureSettings depotIsAPlace)
                    }
                )
                depot { analysis = depotIsAPlace { sentence = "A depot." } }
            )
            `shouldEqual` false
    it "needs both an adverb's slant and a phrase's on the \"where\" verb"
      $ deferred \_ → do
          witnessed [ adverb, phrase ] `shouldEqual` pure true
          witnessed [ adverb ] `shouldEqual` pure false
          witnessed [ phrase ] `shouldEqual` pure false
          witnessed [] `shouldEqual` pure false
    it "passes one slant alone as the plain \"where\" form's witness"
      $ deferred \_ →
          map (exercises "where") (drawingOf [ adverb ]) `shouldEqual` pure true
  where
  depot = { form: "where", analysis: depotIsAPlace, connectors: 1 }
  witnessed = map (exercises "where, adverb and phrase") <<< drawingOf

-- | What a stroke of the width and pattern given draws.
type Part = Stroke → Primitive

-- | The connector, its slant and the parts given, as a drawing.
drawingOf ∷ Array Part → Maybe Drawing
drawingOf parts = drawingWith <$> sequence
  ( [ connector <$> mkStroke (fromInt 75)
        (Dashed { on: fromInt 650, off: fromInt 303 })
    ]
      <> map (_ <$> mkStroke (fromInt 75) Solid) (Array.cons slant parts)
  )
  where
  drawingWith primitives =
    { bounds: box (-20000) (-20000) 20000 20000, primitives }

connector ∷ Part
connector = strokeBetween (at 0 0) (at 330 560)

-- | The "where" slant: it continues the connector down to its foot.
slant ∷ Part
slant = strokeBetween (at 330 560) (at 660 1120)

adverb ∷ Part
adverb = strokeBetween (at 1000 1120) (at 1330 1680)

phrase ∷ Part
phrase stroke = CornerPrimitive
  { from: at 2000 1120, corner: at 2330 1680, to: at 3000 1680, stroke }

strokeBetween ∷ Point → Point → Part
strokeBetween from to stroke = SegmentPrimitive { from, to, stroke }
