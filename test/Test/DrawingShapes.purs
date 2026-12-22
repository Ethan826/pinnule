-- | The shapes the drawing checks read from a drawing's primitives, each
-- | named for the report: a stroke's rectangle, a corner's mitered join
-- | (owner ruling R6), a label's text box and its body above the
-- | baseline, all from `Test.Overlap`, and a curve's envelope, from
-- | `Test.CurveShapes`, apart from layout's own code.
module Test.DrawingShapes
  ( Shape
  , segmentsOf
  , cornerOf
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
  )
import Domain.TextMetrics (TextMetrics, lengthUnits)
import Test.CurveShapes (curveEnvelope)
import Test.Metrics (advanceIn, inkMetrics)
import Test.ForkReading (closingCorners, joinersOf, dashedLevels, xOf, yOf)
import Test.Overlap
  ( Polygon
  , interiorsMeet
  , miterJoin
  , strokeRectangle
  , textQuadrilateral
  )

-- | A shape, named for the report, and its exact polygon, `Nothing` when
-- | it has none.
type Shape = { name ∷ String, polygon ∷ Maybe Polygon }

-- | A primitive's straight strokes: a segment, or a corner's two.
segmentsOf ∷ Primitive → Array Segment
segmentsOf primitive = case primitive of
  SegmentPrimitive segment → [ segment ]
  CornerPrimitive corner → bothOf (cornerSegments corner)
  LabelPrimitive _ → []
  CurvePrimitive _ → []
  where
  bothOf parts = [ parts.first, parts.second ]

cornerOf ∷ Primitive → Maybe Corner
cornerOf primitive = case primitive of
  CornerPrimitive corner → Just corner
  SegmentPrimitive _ → Nothing
  LabelPrimitive _ → Nothing
  CurvePrimitive _ → Nothing

labelOf ∷ Primitive → Maybe Label
labelOf primitive = case primitive of
  LabelPrimitive label → Just label
  SegmentPrimitive _ → Nothing
  CornerPrimitive _ → Nothing
  CurvePrimitive _ → Nothing

curveOf ∷ Primitive → Maybe Curve
curveOf primitive = case primitive of
  CurvePrimitive curve → Just curve
  SegmentPrimitive _ → Nothing
  CornerPrimitive _ → Nothing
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

-- | Only labels inside a closing fork whose joiner joins the corners
-- | and has no correlative link use its ink box (G2e1 ruling 13).
-- | Read the frame from the drawn strokes, independently of layout.
metricsFor ∷ TextMetrics → Drawing → Label → TextMetrics
metricsFor metrics drawing label =
  if label.direction == downward && Array.any inside (joinersOf drawing) then
    inkMetrics metrics label.text
  else metrics
  where
  corners = closingCorners drawing
  inside joiner = fromMaybe false do
    upper ← Array.find ((_ == joiner.from) <<< _.corner) corners
    lower ← Array.find ((_ == joiner.to) <<< _.corner) corners
    pure
      ( upper.to == lower.to && between joiner upper.to label.start
          && not (Array.any (linked joiner upper.to) (dashedLevels drawing))
      )
  between joiner apex point = xOf point > xOf joiner.from
    && xOf point < xOf apex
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
