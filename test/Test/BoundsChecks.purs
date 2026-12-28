-- | The bounds half of the drawing checks (`Test.DrawingChecks`, T03
-- | ruling 4): a drawing's bounds hold each segment's `segmentBounds`
-- | (T01), each corner's join, each curve's ink box and each label's text
-- | box, a horizontal one exactly, a slanted one rounded outward to whole
-- | units and grown by the angle allowance, ceil(advance × 873 /
-- | 10,000,000) + 1. A conjunction layout records on a dashed line is
-- | held by its ink (`Test.RecordedLabels`).
module Test.BoundsChecks
  ( boundsFaults
  , boundsFaultsWith
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum, minimum)
import Data.Maybe (Maybe(..), fromMaybe)
import Domain.Fragment (Crossing)
import Domain.Geometry (Box, Point(..), maxCorner, minCorner, toBigInt)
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
import Test.DrawingShapes
  ( Shape
  , curveOf
  , joinsOf
  , labelOf
  , metricsFor
  , placedJoin
  , placedText
  , segmentsOf
  , unplacedFault
  )
import Test.Metrics (advanceIn)
import Test.Overlap (Polygon, partsPerUnit)
import Test.RecordedLabels (recordedIn, recordedMetrics)

-- | A required box in whole units.
type Corners = { least ∷ Vertex, greatest ∷ Vertex }

type Vertex = { x ∷ BigInt, y ∷ BigInt }

-- | Labels with no exact box, and required boxes the bounds do not hold.
boundsFaults ∷ TextMetrics → Drawing → Array String
boundsFaults = boundsFaultsWith []

-- | The same, each conjunction recorded with a dashed line held by its
-- | ink.
boundsFaultsWith ∷ Array Crossing → TextMetrics → Drawing → Array String
boundsFaultsWith crossings metrics drawing = unplaced <> outside
  where
  labels = Array.mapMaybe labelOf drawing.primitives
  owners = recordedIn crossings labels
  measured = Array.zipWith metricsAt owners labels
  metricsAt owner label =
    { label
    , metrics: recordedMetrics (metricsFor metrics drawing label) owner
        label
    }
  segments = Array.concatMap segmentsOf drawing.primitives
  joins = map placedJoin (Array.concatMap joinsOf drawing.primitives)
  unplaced = Array.mapMaybe unplacedFault
    (map textOf measured <> joins)
  textOf item = placedText item.metrics item.label
  required = map segmentRequirement segments
    <> Array.mapMaybe joinRequirement joins
    <> Array.mapMaybe requiredLabel measured
    <> map curveRequirement (Array.mapMaybe curveOf drawing.primitives)
  outside = Array.mapMaybe (outsideFault drawing.bounds) required
  requiredLabel item = labelRequirement item.metrics item.label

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
