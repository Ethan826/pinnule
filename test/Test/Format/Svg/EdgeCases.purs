-- | A corner drawing and the integer negative zero, the edge cases the
-- | `Format.Svg` spec draws.
module Test.Format.Svg.EdgeCases (cornerDrawing, negativeZero) where

import Prelude

import Data.Int (fromNumber)
import Data.Maybe (Maybe)
import Domain.Geometry (boxOf, fromInt)
import Domain.Primitive (Drawing, Pattern(..), Primitive(..), mkStroke)
import Test.Generators (at)

-- | A light slant turning level at the origin (owner ruling R6).
cornerDrawing ∷ Maybe Drawing
cornerDrawing = drawingOf <$> mkStroke (fromInt 75) Solid
  where
  drawingOf stroke =
    { bounds: boxOf (at (-1000) (-1000)) (at 2000 1000)
    , primitives:
        [ CornerPrimitive
            { from: at (-300) (-400), corner: at 0 0, to: at 1000 0, stroke }
        ]
    }

-- | The integer negative zero: `fromNumber` keeps the sign of a zero, and
-- | `atan2` tells the two zeros apart.
negativeZero ∷ Maybe Int
negativeZero = fromNumber (-0.0)
