-- | What every drawing must satisfy (T03 rulings 4 and 5, amended by R1),
-- | as a list of faults, empty when it holds:
-- |
-- | - its bounds hold every box ruling 4 requires: each segment's
-- |   `segmentBounds` (T01) and each label's text box, a horizontal one
-- |   exactly, a slanted one rounded outward to whole units and grown by
-- |   the angle allowance, ceil(advance × 873 / 10,000,000) + 1;
-- | - no stroke crosses a label's text box (R1), with one narrow exception
-- |   (T04b ruling 3): the label's own line, and the slants hanging from
-- |   it, may cross its descender zone, the part of the box below the
-- |   baseline, and must clear the body above it (`Test.OwnLine` finds
-- |   them, by their position in the drawing, from the drawing and the
-- |   style's text gap alone);
-- | - a slant hanging from a level label's own line crosses the zone only
-- |   where no glyph descends (P2-T04d ruling 6): it keeps an em / 16,
-- |   the label's font size / 16 rounded up, from each glyph's descender
-- |   box, measured as `Test.OverlapMargin.apartBy` measures, and
-- |   equality is clear (`Test.DescenderChecks`);
-- | - a relative possessive's level dashed leg, from the end of a clause
-- |   connector onto a slanted label's own line, may cross that label's
-- |   descender zone too (P3-T02c, owner ruling R7; `Test.OwnLeg`), with
-- |   the same margin from each glyph's descender box turned with the
-- |   label; it clears the body, and every other label's whole box;
-- | - no two labels' boxes overlap. A slanted word hanging under a level
-- |   word uses the tall-letter height for that pair (G2b ruling 10);
-- | - its bounds hold each curve's ink box, and no curve's envelope meets
-- |   a label's text box, decided by the separating axis test along the
-- |   edge normals of both polygons (`Test.Overlap`, `Test.CurveShapes`;
-- |   P2-T05b ruling 2): a curve's envelope is no rectangle, so the four
-- |   fixed axes of layout's strokes cannot decide it.
-- |
-- | Every box here is computed from the drawing's primitives and the
-- | metric alone, apart from layout's own code. Touching is not crossing.
module Test.DrawingChecks
  ( boundsFaults
  , clearanceFaults
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum, minimum)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Geometry
  ( Box
  , Point(..)
  , Units
  , maxCorner
  , minCorner
  , toBigInt
  )
import Domain.Primitive
  ( Curve
  , Drawing
  , Label
  , Segment
  , rightward
  , segmentBounds
  )
import Domain.TextMetrics (TextMetrics)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.CurveShapes (curveInk)
import Test.DescenderChecks (legsNearDescenders, nearDescenders)
import Test.DrawingShapes
  ( Shape
  , bodyOf
  , cornerOf
  , curveOf
  , labelOf
  , meetFault
  , metricsFor
  , placedCurve
  , placedJoin
  , placedStroke
  , placedText
  , segmentsOf
  , unplacedFault
  )
import Test.Metrics (advanceIn)
import Test.OwnLeg (ownLegs)
import Test.OwnLine (Crossers, zoneCrossers)
import Test.Overlap (Polygon, partsPerUnit)
import Test.SlantWordPairs (wordOverlaps)

-- | A required box in whole units.
type Corners = { least ∷ Vertex, greatest ∷ Vertex }

type Vertex = { x ∷ BigInt, y ∷ BigInt }

-- | Labels with no exact box, and required boxes the bounds do not hold.
boundsFaults ∷ TextMetrics → Drawing → Array String
boundsFaults metrics drawing = unplaced <> outside
  where
  labels = Array.mapMaybe labelOf drawing.primitives
  segments = Array.concatMap segmentsOf drawing.primitives
  joins = map placedJoin (Array.mapMaybe cornerOf drawing.primitives)
  unplaced = Array.mapMaybe unplacedFault
    (map textOf labels <> joins)
  textOf label = placedText (metricsFor metrics drawing label) label
  required = map segmentRequirement segments
    <> Array.mapMaybe joinRequirement joins
    <> Array.mapMaybe requiredLabel labels
    <> map curveRequirement (Array.mapMaybe curveOf drawing.primitives)
  outside = Array.mapMaybe (outsideFault drawing.bounds) required
  requiredLabel label = labelRequirement (metricsFor metrics drawing label)
    label

-- | Strokes crossing text boxes, and text boxes overlapping, in a drawing
-- | laid out with the given text gap.
clearanceFaults ∷ TextMetrics → Units → Drawing → Array String
clearanceFaults metrics textGap drawing = unplaced <> crossings <> overlaps
  where
  segments = Array.concatMap segmentsOf drawing.primitives
  labels = Array.mapMaybe labelOf drawing.primitives
  strokes = map placedStroke segments
  joins = map placedJoin (Array.mapMaybe cornerOf drawing.primitives)
  texts = map textOf labels
  textOf label = placedText (metricsAt label) label
  metricsAt = metricsFor metrics drawing
  unplaced = Array.mapMaybe unplacedFault (strokes <> joins <> texts)
  curves = map placedCurve (Array.mapMaybe curveOf drawing.primitives)
  crossings = Array.concatMap labelCrossings labels <> joinCrossings
    <> curveCrossings
  labelCrossings label = crossingsOf (metricsAt label) (toBigInt textGap)
    segments
    label
  joinCrossings = do
    join ← joins
    text ← texts
    meetFault " crosses " join text
  curveCrossings = do
    curve ← curves
    text ← texts
    meetFault " crosses " curve text
  overlaps = wordOverlaps metricsAt (toBigInt textGap) segments labels

-- | Each stroke crossing the label: its own line and the slants hanging
-- | from it are checked against the body, every other stroke against the
-- | whole box; and each slant hanging from a level label's own line, or
-- | stroke carrying one on below where it stops, that comes near one of
-- | its descenders.
crossingsOf
  ∷ TextMetrics → BigInt → Array Segment → Label → Array String
crossingsOf metrics textGap segments label =
  Array.concat (Array.mapWithIndex faultsAt segments) <> descenderFaults
  where
  faultsAt position segment =
    meetFault " crosses " (placedStroke segment) (boxAt position)
  text = placedText metrics label
  body = text { polygon = bodyOf metrics label }
  crossers = maybe noneCross crossersOf (advanceIn metrics label.text)
  noneCross = { carrier: Nothing, hanging: [], continuing: [] } ∷ Crossers
  crossersOf advance = zoneCrossers { label, advance, textGap } segments
  legs = ownLegs label crossers segments
  exempt = Array.fromFoldable crossers.carrier <> crossers.hanging <> legs
  boxAt position = if Array.elem position exempt then body else text
  strokesAt = Array.mapMaybe (Array.index segments)
  descenderFaults =
    nearDescenders metrics label
      (strokesAt (crossers.hanging <> crossers.continuing))
      <> legsNearDescenders metrics label (strokesAt legs)

-- | A join's exact polygon rounded outward to whole units, which the
-- | bounds must hold.
joinRequirement ∷ Shape → Maybe { name ∷ String, corners ∷ Corners }
joinRequirement shape = requirementOf <$> shape.polygon
  where
  requirementOf polygon =
    { name: shape.name, corners: roundedOutward polygon }

-- | A curve's ink box (`Test.CurveShapes`), which the bounds must hold.
curveRequirement ∷ Curve → { name ∷ String, corners ∷ Corners }
curveRequirement curve =
  { name: "ink box of curve " <> show curve.from <> " " <> show curve.to
  , corners: curveInk curve
  }

-- | T01's box for a segment.
segmentRequirement ∷ Segment → { name ∷ String, corners ∷ Corners }
segmentRequirement segment =
  { name: "segment bounds " <> show segment.from <> " " <> show segment.to
  , corners: cornersOf (segmentBounds segment)
  }

-- | Ruling 4's box for a label: its exact corners (oracle parts) rounded
-- | outward to units, and for a slanted label grown by the allowance.
labelRequirement
  ∷ TextMetrics → Label → Maybe { name ∷ String, corners ∷ Corners }
labelRequirement metrics label =
  requirementOf <$> shape.polygon <*> advanceIn metrics label.text
  where
  shape = placedText metrics label
  allowance advance
    | label.direction == rightward = zero
    | otherwise = allowanceFor advance
  requirementOf polygon advance =
    { name: "text box of " <> show label.text
    , corners: grown (allowance advance) (roundedOutward polygon)
    }

-- | ceil(advance × 873 / 10,000,000) + 1.
allowanceFor ∷ BigInt → BigInt
allowanceFor advance = one + ceilingDivide
  (advance * BigInt.fromInt 873)
  (BigInt.fromInt 10000000)

roundedOutward ∷ Polygon → Corners
roundedOutward polygon =
  { least: { x: floorParts (lowest _.x), y: floorParts (lowest _.y) }
  , greatest: { x: ceilParts (highest _.x), y: ceilParts (highest _.y) }
  }
  where
  lowest coordinate = fromMaybe zero (minimum (map coordinate polygon))
  highest coordinate = fromMaybe zero (maximum (map coordinate polygon))
  floorParts value = value / partsPerUnit
  ceilParts value = ceilingDivide value partsPerUnit

grown ∷ BigInt → Corners → Corners
grown amount corners =
  { least: { x: corners.least.x - amount, y: corners.least.y - amount }
  , greatest:
      { x: corners.greatest.x + amount, y: corners.greatest.y + amount }
  }

-- | `div` on `BigInt` rounds down for a positive divisor.
ceilingDivide ∷ BigInt → BigInt → BigInt
ceilingDivide value divisor = negate (negate value / divisor)

cornersOf ∷ Box → Corners
cornersOf box =
  { least: vertexOf (minCorner box), greatest: vertexOf (maxCorner box) }

vertexOf ∷ Point → Vertex
vertexOf (Point point) = { x: toBigInt point.x, y: toBigInt point.y }

outsideFault
  ∷ Box → { name ∷ String, corners ∷ Corners } → Maybe String
outsideFault bounds required =
  if contains (cornersOf bounds) required.corners then Nothing
  else Just fault
  where
  fault = required.name <> " leaves the bounds " <> show bounds

contains ∷ Corners → Corners → Boolean
contains outer inner = outer.least.x <= inner.least.x
  && outer.least.y <= inner.least.y
  && inner.greatest.x <= outer.greatest.x
  && inner.greatest.y <= outer.greatest.y
