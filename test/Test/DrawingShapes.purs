-- | The shapes the drawing checks read from a drawing's primitives, each
-- | named for the report: a stroke's rectangle, a corner's mitered join
-- | (owner ruling R6), a label's text box and its body above the
-- | baseline, all from `Test.Overlap`, and a curve's envelope, from
-- | `Test.CurveShapes`, apart from layout's own code.
module Test.DrawingShapes
  ( Shape
  , segmentsOf
  , joinsOf
  , labelOf
  , curveOf
  , placedStroke
  , placedJoin
  , placedCurve
  , placedText
  , metricsFor
  , bodyOf
  , unplacedFault
  , meetFault
  , pairs
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Geometry (toBigInt)
import Domain.Primitive
  ( Corner
  , Curve
  , Drawing
  , Label
  , Primitive(..)
  , Segment
  , cornerSegments
  , downward
  , polylineCorners
  , polylineSegments
  , upward
  )
import Domain.TextMetrics (TextMetrics, lengthUnits)
import Test.CurveShapes (curveEnvelope)
import Test.Metrics (advanceIn, inkMetrics)
import Test.ForkReading
  ( closingArms
  , closingTriangle
  , joinersOf
  , dashedLevels
  , xOf
  , yOf
  )
import Test.Overlap
  ( Polygon
  , interiorsMeet
  , miterJoin
  , strokeRectangle
  , textQuadrilateral
  )
import Test.OpeningForkReading (openingTriangle)

-- | A shape, named for the report, and its exact polygon, `Nothing` when
-- | it has none.
type Shape = { name ∷ String, polygon ∷ Maybe Polygon }

-- | A primitive's straight strokes: a segment, or a corner's two.
segmentsOf ∷ Primitive → Array Segment
segmentsOf primitive = case primitive of
  SegmentPrimitive segment → [ segment ]
  CornerPrimitive corner → bothOf (cornerSegments corner)
  PolylinePrimitive path → polylineSegments path
  LabelPrimitive _ → []
  CurvePrimitive _ → []
  where
  bothOf parts = [ parts.first, parts.second ]

joinsOf ∷ Primitive → Array Corner
joinsOf primitive = case primitive of
  CornerPrimitive corner → [ corner ]
  PolylinePrimitive path → bothOf (polylineCorners path)
  _ → []
  where
  bothOf corners = [ corners.first, corners.second ]

labelOf ∷ Primitive → Maybe Label
labelOf primitive = case primitive of
  LabelPrimitive label → Just label
  SegmentPrimitive _ → Nothing
  CornerPrimitive _ → Nothing
  PolylinePrimitive _ → Nothing
  CurvePrimitive _ → Nothing

curveOf ∷ Primitive → Maybe Curve
curveOf primitive = case primitive of
  CurvePrimitive curve → Just curve
  SegmentPrimitive _ → Nothing
  CornerPrimitive _ → Nothing
  PolylinePrimitive _ → Nothing
  LabelPrimitive _ → Nothing

-- | A curve's envelope (`Test.CurveShapes`), checked against every
-- | label's whole text box.
placedCurve ∷ Curve → Shape
placedCurve curve =
  { name: "curve " <> show curve.from <> " " <> show curve.to
  , polygon: Just (curveEnvelope curve)
  }

placedStroke ∷ Segment → Shape
placedStroke segment =
  { name: "stroke " <> show segment.from <> " " <> show segment.to
  , polygon: strokeRectangle segment
  }

-- | The join a corner adds to its two strokes, checked against every
-- | label's whole text box.
placedJoin ∷ Corner → Shape
placedJoin corner =
  { name: "join at " <> show corner.corner, polygon: miterJoin corner }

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

-- | A printed fork whose joiner meets its corners and has no
-- | correlative link uses ink boxes for its conjunctions.
-- | Read the frame from the drawn strokes, using the tine ends for both
-- | tucked arms and mitered corners. The opening triangle reader only
-- | recognizes the print angles. Nearby correlative links belong to
-- | other frames, since a correlative opening fork uses the old angle.
metricsFor ∷ TextMetrics → Drawing → Label → TextMetrics
metricsFor metrics drawing label =
  if Array.any inside (joinersOf drawing) then
    inkMetrics metrics label.text
  else metrics
  where
  inside joiner = fromMaybe false do
    apex ← triangle joiner
    pure
      ( between joiner apex label.start
          && not (hasCorrelative joiner apex)
      )
  hasCorrelative joiner apex = label.direction == downward
    && Array.any (linked joiner apex) (dashedLevels drawing)
  triangle joiner
    | label.direction == upward = openingTriangle drawing joiner
    | label.direction == downward = closingTriangle (closingArms drawing) joiner
    | otherwise = Nothing
  between joiner apex point = xOf point > min (xOf joiner.from) (xOf apex)
    && xOf point < max (xOf joiner.from) (xOf apex)
    && yOf point > yOf joiner.from
    && yOf point < yOf joiner.to
  linked joiner apex segment = between joiner apex segment.from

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

-- | The fault, when both polygons exist and their interiors meet.
meetFault ∷ String → Shape → Shape → Array String
meetFault verb a b = Array.filter meets [ a.name <> verb <> b.name ]
  where
  meets _ = fromMaybe false (interiorsMeet <$> a.polygon <*> b.polygon)
