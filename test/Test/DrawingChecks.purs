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
-- | - no two labels' text boxes overlap.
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
  ( Drawing
  , Label
  , Primitive(..)
  , Segment
  , rightward
  , segmentBounds
  )
import Domain.TextMetrics (TextMetrics, lengthUnits)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Metrics (advanceIn)
import Test.OwnLine (zoneCrossers)
import Test.Overlap
  ( Polygon
  , interiorsMeet
  , strokeRectangle
  , textQuadrilateral
  )

-- | A shape, named for the report, and its exact polygon, `Nothing` when
-- | it has none.
type Shape = { name ∷ String, polygon ∷ Maybe Polygon }

-- | A required box in whole units.
type Corners = { least ∷ Vertex, greatest ∷ Vertex }

type Vertex = { x ∷ BigInt, y ∷ BigInt }

-- | Labels with no exact box, and required boxes the bounds do not hold.
boundsFaults ∷ TextMetrics → Drawing → Array String
boundsFaults metrics drawing = unplaced <> outside
  where
  labels = Array.mapMaybe labelOf drawing.primitives
  segments = Array.mapMaybe segmentOf drawing.primitives
  unplaced = Array.mapMaybe unplacedFault (map (placedText metrics) labels)
  required = map segmentRequirement segments
    <> Array.mapMaybe (labelRequirement metrics) labels
  outside = Array.mapMaybe (outsideFault drawing.bounds) required

-- | Strokes crossing text boxes, and text boxes overlapping, in a drawing
-- | laid out with the given text gap.
clearanceFaults ∷ TextMetrics → Units → Drawing → Array String
clearanceFaults metrics textGap drawing = unplaced <> crossings <> overlaps
  where
  segments = Array.mapMaybe segmentOf drawing.primitives
  labels = Array.mapMaybe labelOf drawing.primitives
  strokes = map placedStroke segments
  texts = map (placedText metrics) labels
  unplaced = Array.mapMaybe unplacedFault (strokes <> texts)
  crossings = Array.concatMap
    (crossingsOf metrics (toBigInt textGap) segments)
    labels
  overlaps = do
    pair ← pairs texts
    meetFault " overlaps " pair.first pair.second

-- | Each stroke crossing the label: its own line and the slants hanging
-- | from it are checked against the body, every other stroke against the
-- | whole box.
crossingsOf
  ∷ TextMetrics → BigInt → Array Segment → Label → Array String
crossingsOf metrics textGap segments label =
  Array.concat (Array.mapWithIndex faultsAt segments)
  where
  faultsAt position segment =
    meetFault " crosses " (placedStroke segment) (boxAt position)
  text = placedText metrics label
  body = text { polygon = bodyOf metrics label }
  exempt = maybe [] crossersOf (advanceIn metrics label.text)
  crossersOf advance = zoneCrossers { label, advance, textGap } segments
  boxAt position = if Array.elem position exempt then body else text

segmentOf ∷ Primitive → Maybe Segment
segmentOf primitive = case primitive of
  SegmentPrimitive segment → Just segment
  LabelPrimitive _ → Nothing

labelOf ∷ Primitive → Maybe Label
labelOf primitive = case primitive of
  LabelPrimitive label → Just label
  SegmentPrimitive _ → Nothing

placedStroke ∷ Segment → Shape
placedStroke segment =
  { name: "stroke " <> show segment.from <> " " <> show segment.to
  , polygon: strokeRectangle segment
  }

-- | A label's text box; none when the metric cannot measure its text.
placedText ∷ TextMetrics → Label → Shape
placedText metrics label =
  { name: "label " <> show label.text
  , polygon: advanceIn metrics label.text >>= quadrilateralOf
  }
  where
  quadrilateralOf advance = textQuadrilateral
    { start: label.start
    , direction: label.direction
    , advance
    , above: toBigInt (lengthUnits metrics.ascent)
    , below: toBigInt (lengthUnits metrics.descent)
    }

-- | The part of a label's text box above its baseline.
bodyOf ∷ TextMetrics → Label → Maybe Polygon
bodyOf metrics label = advanceIn metrics label.text >>= quadrilateralOf
  where
  quadrilateralOf advance = textQuadrilateral
    { start: label.start
    , direction: label.direction
    , advance
    , above: toBigInt (lengthUnits metrics.ascent)
    , below: zero
    }

unplacedFault ∷ Shape → Maybe String
unplacedFault shape = maybe (Just (shape.name <> " has no exact polygon"))
  (const Nothing)
  shape.polygon

-- | T01's box for a segment.
segmentRequirement ∷ Segment → { name ∷ String, corners ∷ Corners }
segmentRequirement segment =
  { name: "segment bounds " <> show segment.from <> " " <> show segment.to
  , corners: cornersOf (segmentBounds segment)
  }

-- | Ruling 4's box for a label: its exact corners (tenths) rounded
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
  { least: { x: floorTenths (lowest _.x), y: floorTenths (lowest _.y) }
  , greatest: { x: ceilTenths (highest _.x), y: ceilTenths (highest _.y) }
  }
  where
  lowest coordinate = fromMaybe zero (minimum (map coordinate polygon))
  highest coordinate = fromMaybe zero (maximum (map coordinate polygon))
  floorTenths value = value / ten
  ceilTenths value = ceilingDivide value ten
  ten = BigInt.fromInt 10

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

-- | The fault, when both polygons exist and their interiors meet.
meetFault ∷ String → Shape → Shape → Array String
meetFault verb a b = Array.filter meets [ a.name <> verb <> b.name ]
  where
  meets _ = fromMaybe false (interiorsMeet <$> a.polygon <*> b.polygon)

-- | Every pair of distinct items, each pair once.
pairs ∷ ∀ a. Array a → Array { first ∷ a, second ∷ a }
pairs items = do
  first ← indexedItems
  second ← indexedItems
  Array.filter (const (first.index < second.index))
    [ { first: first.item, second: second.item } ]
  where
  indexedItems = Array.mapWithIndex indexed items
  indexed index item = { index, item }
