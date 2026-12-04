-- | The clearance oracle's check of a level label's descenders (P2-T04d
-- | ruling 6): each slant hanging from the label's own line keeps an em /
-- | 16, the label's font size / 16 rounded up, from each glyph's descender
-- | box, by `Test.OverlapMargin`'s measure. The boxes come from the
-- | metric's descenders (ruling 1, read from `descenders.json` for a
-- | configured font) placed at the label's start, and the slants from
-- | the drawing (`Test.OwnLine`), apart from layout's own code.
module Test.DescenderChecks (nearDescenders) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Maybe (maybe)
import Domain.Geometry (Point(..), toBigInt)
import Domain.Primitive (Label, Segment, rightward)
import Domain.TextMetrics (TextMetrics)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.DrawingShapes (placedStroke)
import Test.Overlap (Polygon, strokeRectangle)
import Test.OverlapMargin (apartBy)

-- | A descender box as a rectangle in tenths, and its character.
type Descender = { character ∷ String, polygon ∷ Polygon }

sixteen ∷ BigInt
sixteen = BigInt.fromInt 16

ten ∷ BigInt
ten = BigInt.fromInt 10

-- | Each slant, of those given as hanging from the label's own line, that
-- | comes within an em / 16 of one of the label's descender boxes, as a
-- | fault naming the slant and the glyph. A slanted label's own line is a
-- | slant, and nothing here applies.
nearDescenders ∷ TextMetrics → Label → Array Segment → Array String
nearDescenders metrics label slants
  | label.direction /= rightward = []
  | otherwise = do
      descender ← descenderShapes metrics label
      slant ← slants
      Array.filter (tooNear (marginOf label) descender slant)
        [ faultOf (marginOf label) label slant descender ]

-- | An em / 16 at the label's font size, rounded up.
marginOf ∷ Label → BigInt
marginOf label = negate (negate (toBigInt label.fontSize) / sixteen)

tooNear ∷ BigInt → Descender → Segment → String → Boolean
tooNear margin descender slant _ = maybe false
  (not <<< apartBy margin descender.polygon)
  (strokeRectangle slant)

faultOf ∷ BigInt → Label → Segment → Descender → String
faultOf margin label slant descender = (placedStroke slant).name
  <> " comes within "
  <> BigInt.toString margin
  <> " of the descender of "
  <> show descender.character
  <> " in label "
  <> show label.text

-- | The label's descender boxes, each a rectangle in tenths from its
-- | baseline down, and the character it belongs to.
descenderShapes ∷ TextMetrics → Label → Array Descender
descenderShapes metrics label =
  either (const []) (map shapeOf) (metrics.descenders label.text)
  where
  start = startOf label.start
  shapeOf descender =
    { character: descender.character
    , polygon:
        [ corner descender.left zero
        , corner descender.right zero
        , corner descender.right (toBigInt descender.depth)
        , corner descender.left (toBigInt descender.depth)
        ]
    }
  corner x y = { x: ten * (start.x + toBigInt x), y: ten * (start.y + y) }

startOf ∷ Point → { x ∷ BigInt, y ∷ BigInt }
startOf (Point point) = { x: toBigInt point.x, y: toBigInt point.y }
