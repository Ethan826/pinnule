-- | The clearance oracle's check of a level label's descenders (P2-T04d
-- | ruling 6): each slant hanging from the label's own line keeps an em /
-- | 16, the label's font size / 16 rounded up, from each glyph's descender
-- | box, by `Test.OverlapMargin`'s measure. The boxes come from the
-- | metric's descenders (ruling 1, read from `descenders.json` for a
-- | configured font) placed at the label's start, and the slants from
-- | the drawing (`Test.OwnLine`), apart from layout's own code.
-- |
-- | A relative possessive's leg onto a slanted label's own line keeps the
-- | same margin from that label's descender boxes, turned with the label
-- | (P3-T02c, owner ruling R7; the leg found by `Test.OwnLeg`).
-- |
-- | A box given, a recorded conjunction's ink box, must not overlap a
-- | descender box of another label, which may reach below that label's
-- | own box (G4b, ruling R22).
module Test.DescenderChecks
  ( nearDescenders
  , legsNearDescenders
  , descenderShapes
  , overDescenders
  ) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Maybe (Maybe(..), maybe)
import Domain.Geometry (Point(..), toBigInt)
import Domain.Primitive
  ( Label
  , Segment
  , directionX
  , directionY
  , rightward
  )
import Domain.TextMetrics (TextMetrics)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.DrawingShapes (Shape, meetFault, placedStroke)
import Test.Overlap (Polygon, inParts, strokeRectangle, unitAtScale)
import Test.OverlapMargin (apartBy, apartByFigure)

-- | A descender box as a rectangle in oracle parts, and its character.
type Descender = { character ∷ String, polygon ∷ Polygon }

sixteen ∷ BigInt
sixteen = BigInt.fromInt 16

-- | Each slant, of those given as hanging from the label's own line, that
-- | comes within an em / 16 of one of the label's descender boxes, as a
-- | fault naming the slant and the glyph. A slanted label's own line is a
-- | slant, and nothing here applies.
nearDescenders ∷ TextMetrics → Label → Array Segment → Array String
nearDescenders metrics label slants
  | label.direction /= rightward = []
  | otherwise = legsNearDescenders metrics label slants

-- | Each stroke given that comes within an em / 16 of one of the label's
-- | descender boxes, in whatever direction the label reads, as a fault
-- | naming the stroke and the glyph.
legsNearDescenders ∷ TextMetrics → Label → Array Segment → Array String
legsNearDescenders metrics label strokes = do
  descender ← descenderShapes metrics label
  stroke ← strokes
  Array.filter (tooNear (marginOf label) descender stroke)
    [ faultOf (marginOf label) label stroke descender ]

-- | Each descender box of the label, measured by the metrics given, that
-- | the box given overlaps, as a fault naming both. Touching is not
-- | overlapping.
overDescenders ∷ Shape → TextMetrics → Label → Array String
overDescenders box metrics label = do
  descender ← descenderShapes metrics label
  meetFault " overlaps " box
    { name: "the descender of " <> show descender.character
        <> " in label "
        <> show label.text
    , polygon: Just descender.polygon
    }

-- | An em / 16 at the label's font size, rounded up.
marginOf ∷ Label → BigInt
marginOf label = negate (negate (toBigInt label.fontSize) / sixteen)

tooNear ∷ BigInt → Descender → Segment → String → Boolean
tooNear margin descender slant _ = maybe false
  (not <<< clearance margin descender.polygon)
  (strokeRectangle slant)
  where
  Point from = slant.from
  Point to = slant.to
  run = toBigInt to.x - toBigInt from.x
  fall = toBigInt from.y - toBigInt to.y
  clearance =
    if run > zero && run * BigInt.fromInt 21 == fall * BigInt.fromInt 20 then
      apartByFigure
    else apartBy

faultOf ∷ BigInt → Label → Segment → Descender → String
faultOf margin label slant descender = (placedStroke slant).name
  <> " comes within "
  <> BigInt.toString margin
  <> " of the descender of "
  <> show descender.character
  <> " in label "
  <> show label.text

-- | The label's descender boxes, each a rectangle in oracle parts from its
-- | baseline down, turned with the label, and the character it belongs
-- | to; none for a label whose direction has no whole length in oracle parts.
descenderShapes ∷ TextMetrics → Label → Array Descender
descenderShapes metrics label = maybe [] boxesAlong (unitAtScale direction)
  where
  boxesAlong unit = either (const []) (map (shapeOf unit))
    (metrics.descenders label.text)
  start = inParts label.start
  direction =
    { x: BigInt.fromInt (directionX label.direction)
    , y: BigInt.fromInt (directionY label.direction)
    }
  shapeOf unit descender =
    { character: descender.character
    , polygon:
        [ corner unit (toBigInt descender.left) zero
        , corner unit (toBigInt descender.right) zero
        , corner unit (toBigInt descender.right) (toBigInt descender.depth)
        , corner unit (toBigInt descender.left) (toBigInt descender.depth)
        ]
    }
  corner unit along across =
    { x: start.x + along * unit.x - across * unit.y
    , y: start.y + along * unit.y + across * unit.x
    }
