-- | A quadratic curve as `Format.Svg` writes it (P2-T05b ruling 1): one
-- | unfilled `path`, its `M` and `Q` commands, with the stroke attributes
-- | and number formatting of the other primitives.
module Test.Format.SvgCurve (svgCurveSpec) where

import Prelude

import Data.Maybe (Maybe)
import Domain.Geometry (boxOf, fromInt)
import Domain.Primitive (Drawing, Pattern(..), Primitive(..), mkStroke)
import Test.Deferred (deferred)
import Test.Format.Svg.Fixtures (documentOf, render, style)
import Test.Generators (at)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions.String (shouldContain)

svgCurveSpec ∷ Spec Unit
svgCurveSpec = describe "Format.Svg, curves" do
  it "writes a solid curve as one unfilled path" $ deferred \_ →
    documentOf (render style (curveDrawing Solid)) `shouldContain`
      ( "<path d=\"M 1.00 -2.00 Q -0.51 3.50 1.00 5.00\""
          <> " fill=\"none\" stroke=\"black\" stroke-width=\"0.75\"/>\n"
      )
  it "gives a dotted curve the dash and gap of its width" $ deferred \_ →
    documentOf (render style (curveDrawing Dotted)) `shouldContain`
      ( "<path d=\"M 1.00 -2.00 Q -0.51 3.50 1.00 5.00\""
          <> " fill=\"none\" stroke=\"black\" stroke-width=\"0.75\""
          <> " stroke-dasharray=\"0.75 0.75\"/>\n"
      )

-- | One curve, bulging left, in a box that holds it.
curveDrawing ∷ Pattern → Maybe Drawing
curveDrawing pattern = drawingOf <$> mkStroke (fromInt 75) pattern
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
