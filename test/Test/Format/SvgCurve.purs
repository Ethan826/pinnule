-- | A quadratic curve as `Format.Svg` writes it (P2-T05b ruling 1): one
-- | unfilled `path`, its `M` and `Q` commands, with the stroke attributes
-- | and number formatting of the other primitives.
module Test.Format.SvgCurve (svgCurveSpec) where

import Prelude

import Data.Maybe (Maybe)
import Domain.Geometry (boxOf, fromInt)
import Domain.Primitive (Drawing, Pattern(..), Primitive(..), mkStroke)
import Test.Deferred (deferred)
import Test.Format.Svg.Fixtures (documentOf, render, sampleDash, style)
import Test.Generators (at)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions.String (shouldContain)

svgCurveSpec ∷ Spec Unit
svgCurveSpec = describe "Format.Svg, curves" do
  it "writes a solid curve as one unfilled path" $ deferred \_ →
    documentOf (render style (curveDrawing Solid)) `shouldContain`
      ( "<path d=\"M 0.100 -0.200 Q -0.051 0.350 0.100 0.500\""
          <> " fill=\"none\" stroke=\"black\" stroke-width=\"0.075\"/>\n"
      )
  it "writes a dashed curve's dash and gap" $ deferred \_ →
    documentOf (render style (curveDrawing sampleDash)) `shouldContain`
      ( "<path d=\"M 0.100 -0.200 Q -0.051 0.350 0.100 0.500\""
          <> " fill=\"none\" stroke=\"black\" stroke-width=\"0.075\""
          <> " stroke-dasharray=\"0.650 0.303\"/>\n"
      )
  it "keeps the dash and gap when only the stroke width changes"
    $ deferred \_ →
        documentOf (render style (curveAt 750 sampleDash)) `shouldContain`
          ( "stroke-width=\"0.750\""
              <> " stroke-dasharray=\"0.650 0.303\"/>\n"
          )

-- | One curve, bulging left, in a box that holds it.
curveDrawing ∷ Pattern → Maybe Drawing
curveDrawing = curveAt 75

curveAt ∷ Int → Pattern → Maybe Drawing
curveAt width pattern = drawingOf <$> mkStroke (fromInt width) pattern
  where
  drawingOf stroke =
    { bounds: boxOf (at (-1000) (-1000)) (at 1000 1000)
    , primitives:
        [ CurvePrimitive
            { from: at 100 (-200)
            , control: at (-51) 350
            , to: at 100 500
            , stroke
            }
        ]
    }
