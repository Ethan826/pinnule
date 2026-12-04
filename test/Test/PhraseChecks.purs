-- | What the phrase tests read from a drawing, from its primitives and the
-- | metric alone, apart from layout's code (notation reference 2.8): a
-- | phrase's horizontal, the object standing on it, the connectors at
-- | right angles to a slant, the text box of a label, and whether two
-- | shapes lie a margin apart along one of the four axes layout draws on,
-- | the separating axes of its rectangles (Gottschalk, Lin and Manocha,
-- | "OBBTree", 1996).
module Test.PhraseChecks
  ( horizontalOf
  , objectOn
  , connectorsOf
  , cornersOf
  , gapsBetween
  , labelsNamed
  , textPolygon
  , angleAllowanceOf
  , clearBy
  , stepsAlong
  , movedSegment
  , movedLabel
  , xOf
  , yOf
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum, minimum)
import Data.Maybe (Maybe(..), fromMaybe)
import Domain.Extent (Extent, bandsOf)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , displace
  , fromBigInt
  , toBigInt
  )
import Domain.Primitive
  ( Corner
  , Drawing
  , Label
  , Primitive(..)
  , Segment
  , rightward
  )
import Domain.TextMetrics (TextMetrics, lengthUnits)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.LayoutDiagrams (isLevel, labelsOf, segmentsOf)
import Test.LayoutLegChecks (ownSlant)
import Test.Metrics (advanceIn)
import Test.Overlap (Polygon, textQuadrilateral)

type Axis = { x ∷ BigInt, y ∷ BigInt, length ∷ BigInt }

-- | The level stroke that leaves the label's own slant to the right from
-- | a point after its start: at its end, where the slant turns into it
-- | (owner ruling R6), or before, where the slant runs on to the legs of
-- | a second adverb of the whole phrase: the phrase's horizontal.
horizontalOf ∷ Units → Drawing → Label → Maybe Segment
horizontalOf textGap drawing label = do
  slant ← ownSlant textGap drawing label
  Array.find (leaves slant) (segmentsOf drawing)
  where
  leaves slant segment = isLevel segment
    && xOf segment.to > xOf segment.from
    && onPastStart slant segment.from

-- | The level label standing on the horizontal: its start the text gap
-- | above it, between its ends.
objectOn ∷ Units → Drawing → Segment → Maybe Label
objectOn textGap drawing horizontal = Array.find stands (labelsOf drawing)
  where
  stands label = label.direction == rightward
    && yOf label.start == yOf horizontal.from - toBigInt textGap
    && xOf horizontal.from < xOf label.start
    && xOf label.start < xOf horizontal.to

-- | Every stroke running down and left along (-4, 3), at right angles to
-- | the slants: the connectors that join an adverb of a whole phrase to
-- | its junction (owner ruling R1).
connectorsOf ∷ Drawing → Array Segment
connectorsOf drawing = Array.filter across (segmentsOf drawing)
  where
  across segment = run segment.from segment.to
  run start end = xOf end < xOf start
    && three * (xOf start - xOf end) == four * (yOf end - yOf start)

-- | Every corner drawn: a slant turning into its phrase's horizontal.
cornersOf ∷ Drawing → Array Corner
cornersOf drawing = Array.mapMaybe cornerOf drawing.primitives
  where
  cornerOf primitive = case primitive of
    CornerPrimitive corner → Just corner
    SegmentPrimitive _ → Nothing
    LabelPrimitive _ → Nothing
    CurvePrimitive _ → Nothing

-- | For each band both extents occupy, how far the second's left lies
-- | right of the first's right: the gap Kennedy's fit keeps.
gapsBetween ∷ Extent → Extent → Array BigInt
gapsBetween first second = Array.concatMap gapsAt (bandsOf first)
  where
  gapsAt band = map (gapFrom band) (Array.filter (sameBand band) others)
  others = bandsOf second
  sameBand band other = other.band == band.band
  gapFrom band other =
    toBigInt other.interval.left - toBigInt band.interval.right

-- | Every label with the text, in drawing order.
labelsNamed ∷ String → Drawing → Array Label
labelsNamed text drawing = Array.filter named (labelsOf drawing)
  where
  named label = label.text == text

-- | A label's exact text box in tenths, from its advance, the ascent and
-- | the descent.
textPolygon ∷ TextMetrics → Label → Maybe Polygon
textPolygon metrics label = advanceIn metrics label.text >>= quadrilateral
  where
  quadrilateral advance = textQuadrilateral
    { start: label.start
    , direction: label.direction
    , advance
    , above: toBigInt (lengthUnits metrics.ascent)
    , below: toBigInt (lengthUnits metrics.descent)
    }

-- | The most a point of the label moves for the error of its printed
-- | angle, as T03 ruling 4 bounds it: 1 + ceil((advance + the larger of
-- | ascent and descent) × 873 / 10,000,000).
angleAllowanceOf ∷ TextMetrics → Label → BigInt
angleAllowanceOf metrics label = one + ceilingDivide
  ((advance + max ascent descent) * BigInt.fromInt 873)
  (BigInt.fromInt 10000000)
  where
  advance = fromMaybe zero (advanceIn metrics label.text)
  ascent = toBigInt (lengthUnits metrics.ascent)
  descent = toBigInt (lengthUnits metrics.descent)

-- | Whether two convex polygons, in tenths, lie at least `margin` units
-- | apart along x, y, (3, 4) or (-4, 3). Projections onto an axis of
-- | length n are n times the distance, so the gap is compared with
-- | 10 × margin × n.
clearBy ∷ BigInt → Polygon → Polygon → Boolean
clearBy margin a b = Array.any apart axes
  where
  apart axis = gapAlong axis >= margin * BigInt.fromInt 10 * axis.length
  gapAlong axis = max (least axis b - greatest axis a)
    (least axis a - greatest axis b)
  projections axis polygon = map (dot axis) polygon
  least axis polygon = fromMaybe zero (minimum (projections axis polygon))
  greatest axis polygon = fromMaybe zero (maximum (projections axis polygon))
  dot axis vertex = axis.x * vertex.x + axis.y * vertex.y

axes ∷ Array Axis
axes =
  [ { x: one, y: zero, length: one }
  , { x: zero, y: one, length: one }
  , { x: BigInt.fromInt 3, y: BigInt.fromInt 4, length: BigInt.fromInt 5 }
  , { x: BigInt.fromInt (-4), y: BigInt.fromInt 3, length: BigInt.fromInt 5 }
  ]

-- | `steps` steps of (3, 4), negative for up the slant.
stepsAlong ∷ Int → Offset
stepsAlong steps = Offset
  { x: fromBigInt (BigInt.fromInt (3 * steps))
  , y: fromBigInt (BigInt.fromInt (4 * steps))
  }

movedSegment ∷ Offset → Segment → Segment
movedSegment offset segment = segment
  { from = displace segment.from offset, to = displace segment.to offset }

movedLabel ∷ Offset → Label → Label
movedLabel offset label = label { start = displace label.start offset }

-- | Whether the point lies on the slant's center line, after its start
-- | and no further than its end.
onPastStart ∷ Segment → Point → Boolean
onPastStart slant point = four * run.x == three * run.y && run.x > zero
  && yOf point <= yOf slant.to
  where
  run = { x: xOf point - xOf slant.from, y: yOf point - yOf slant.from }

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y

ceilingDivide ∷ BigInt → BigInt → BigInt
ceilingDivide value divisor = negate (negate value / divisor)

three ∷ BigInt
three = BigInt.fromInt 3

four ∷ BigInt
four = BigInt.fromInt 4
