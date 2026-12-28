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
-- | A conjunction layout records on a dashed line is compared by its ink,
-- | and with its own dashed line by its letters above the base alone,
-- | since its descenders cross that line as a word's cross its line
-- | (`Test.RecordedLabels`). A recorded dashed line is no label's own
-- | line by position: a label no record answers meets it with its whole
-- | box. Each recorded line answers one stroke, so an exact copy of it
-- | meets every label with its whole box too. A recorded conjunction's
-- | ink box must not overlap a descender box of another label either,
-- | which may reach below that label's box (G4b, ruling R22). The bounds
-- | half is in `Test.BoundsChecks`.
module Test.DrawingChecks
  ( module Test.BoundsChecks
  , clearanceFaults
  , clearanceFaultsWith
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (any)
import Data.Maybe (Maybe(..), isJust, maybe)
import Data.Tuple (Tuple(..), snd)
import Domain.Fragment (Crossing)
import Domain.Geometry (Units, toBigInt)
import Domain.Primitive (Drawing, Label, Segment)
import Domain.TextMetrics (TextMetrics)
import JS.BigInt (BigInt)
import Test.BoundsChecks (boundsFaults, boundsFaultsWith)
import Test.DescenderChecks
  ( legsNearDescenders
  , nearDescenders
  , overDescenders
  )
import Test.DrawingShapes
  ( bodyOf
  , joinsOf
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
import Test.RecordedLabels
  ( Answered
  , answeredIn
  , lastWordsIn
  , recordedMetrics
  )
import Test.SlantWordPairs (wordOverlaps)

-- | A label, the metrics it is compared with, and the dashed line it
-- | stands on, if layout records it there.
type Measured =
  { label ∷ Label
  , metrics ∷ TextMetrics
  , owner ∷ Maybe Answered
  , lastOn ∷ Maybe Answered
  }

-- | Strokes crossing text boxes, and text boxes overlapping, in a drawing
-- | laid out with the given text gap.
clearanceFaults ∷ TextMetrics → Units → Drawing → Array String
clearanceFaults = clearanceFaultsWith []

-- | The same, each conjunction recorded with a dashed line compared by
-- | its ink, and with that line by its letters above the base.
clearanceFaultsWith
  ∷ Array Crossing → TextMetrics → Units → Drawing → Array String
clearanceFaultsWith recorded metrics textGap drawing =
  unplaced <> crossings <> overlaps
  where
  segments = Array.concatMap segmentsOf drawing.primitives
  labels = Array.mapMaybe labelOf drawing.primitives
  measured = Array.zipWith measuredOf
    (Array.zip (answeredIn recorded segments labels) lastWords)
    labels
  lastWords = lastWordsIn metrics (toBigInt textGap) recorded segments
    labels
  measuredOf (Tuple owner lastOn) label =
    { label
    , metrics: recordedMetrics (metricsFor metrics drawing label) owner label
    , owner
    , lastOn
    }
  strokes = map placedStroke segments
  joins = map placedJoin (Array.concatMap joinsOf drawing.primitives)
  texts = map textOf measured
  textOf item = placedText item.metrics item.label
  unplaced = Array.mapMaybe unplacedFault (strokes <> joins <> texts)
  curves = map placedCurve (Array.mapMaybe curveOf drawing.primitives)
  crossings = Array.concatMap labelCrossings measured <> joinCrossings
    <> curveCrossings
  labelCrossings item = crossingsOf item (toBigInt textGap)
    (map _.line recorded)
    segments
  joinCrossings = do
    join ← joins
    text ← texts
    meetFault " crosses " join text
  curveCrossings = do
    curve ← curves
    text ← texts
    meetFault " crosses " curve text
  overlaps =
    wordOverlaps (toBigInt textGap) segments
      (map labelMetrics measured)
      <> recordedOverDescenders measured
  labelMetrics item = { label: item.label, metrics: item.metrics }

-- | Each recorded conjunction's ink box overlapping a descender box of
-- | another label, which may reach below that label's own box (G4b,
-- | ruling R22).
recordedOverDescenders ∷ Array Measured → Array String
recordedOverDescenders measured = do
  Tuple at item ← Array.filter (isJust <<< _.owner <<< snd) indexed
  Tuple otherAt other ← indexed
  if at == otherAt then []
  else overDescenders (placedText item.metrics item.label) other.metrics
    other.label
  where
  indexed = Array.mapWithIndex Tuple measured

-- | Each stroke crossing the label: its own line and the slants hanging
-- | from it are checked against the body, every other stroke against the
-- | whole box; and each slant hanging from a level label's own line, or
-- | stroke carrying one on below where it stops, that comes near one of
-- | its descenders. A conjunction recorded on a dashed line meets that
-- | line with its body alone, and so does the word on its last slant. A
-- | recorded dashed line is no label's carrier by its position: only a
-- | record (`Test.RecordedLabels`) lets a label's descenders cross it, so
-- | a label no record answers meets that line with its whole box. The
-- | slants hanging from it, and the strokes carrying them on, are found
-- | and checked as for any other carrier, against the body and a hair
-- | from each descender.
crossingsOf
  ∷ Measured → BigInt → Array Segment → Array Segment → Array String
crossingsOf { label, metrics, owner, lastOn } textGap dashed segments =
  Array.concat (Array.mapWithIndex faultsAt segments) <> descenderFaults
  where
  faultsAt position segment =
    meetFault " crosses " (placedStroke segment) (boxAt position segment)
  text = placedText metrics label
  body = text { polygon = bodyOf metrics label }
  crossers = maybe noneCross crossersOf (advanceIn metrics label.text)
  noneCross = { carrier: Nothing, hanging: [], continuing: [] } ∷ Crossers
  crossersOf advance = zoneCrossers { label, advance, textGap } segments
  carrierExempt = Array.filter (not <<< onDashed)
    (Array.fromFoldable crossers.carrier)
  onDashed position =
    any (flip Array.elem dashed) (Array.index segments position)
  legs = ownLegs label crossers segments
  exempt = carrierExempt <> crossers.hanging <> legs
  boxAt position _
    | Array.elem position exempt || ownLine position = body
    | otherwise = text
  ownLine position = answers owner position || answers lastOn position
  answers line position = (line >>= _.at) == Just position
  strokesAt = Array.mapMaybe (Array.index segments)
  descenderFaults =
    nearDescenders metrics label
      (strokesAt (crossers.hanging <> crossers.continuing))
      <> legsNearDescenders metrics label (strokesAt legs)
