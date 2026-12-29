-- | Levels with pending clauses, built for the tests of P3-T02a (ruling
-- | 6): real slots, with their slants and phrases, measured and laid on
-- | one baseline by `Features.Layout.Line`, each given a synthetic
-- | clause (`Test.ConnectorClauses`) at an anchor under a word, through
-- | `withPendingOn`, before the line is laid, the anchor's ray carrying
-- | the line the anchor sits on, as the slot drew it, or the baseline
-- | once drawn (review 4, F1). A planned clause that finds no anchor
-- | leaves no level built (`levelOf`), or one the generated property
-- | discards and counts (`anchoredLevel`), never one built without it
-- | (review 4, F5).
-- |
-- | The anchor is the leftmost point under the word, on its line, in
-- | steps of `anchorStep`, from which a connector running down the slant
-- | crosses nothing of the slot but that line (`Test.ConnectorChecks`):
-- | a stand-in for the design's anchor rule (R2-21), which P3-T02b
-- | builds.
module Test.ConnectorLevels
  ( SlotPlan
  , Planned
  , Level
  , levelOf
  , anchoredLevel
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), note)
import Data.Maybe (Maybe(..), maybe)
import Data.Traversable (sequence, traverse)
import Data.Variant (Variant)
import Domain.Diagram (Continuation, Divider(..), Part(..), Role(..), Slot)
import Domain.Fragment
  ( Anchors
  , Fragment
  , Pending(..)
  , extentOfShapes
  , overlayAll
  , unconnected
  )
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , displace
  , divideRoundingUp
  , fromInt
  , maxCorner
  , negateUnits
  , times
  )
import Domain.Primitive (Primitive(..), Segment, rightward, segmentBounds)
import Domain.Shear (Heading(..), shearPoint)
import Domain.TextMetrics (TextMetrics)
import Features.Layout.Branch (partFragment)
import Features.Layout.Connector (ConnectorErrors, withPendingOn)
import Features.Layout.Line (Measured, MeasurePart, lineOf)
import Features.Layout.LineMeasure (Way(..))
import Features.Layout.Style (Style, settingsOf, strokeFor)
import Features.Layout.StrokePolygon (levelPolygon)
import JS.BigInt as BigInt
import Test.ConnectorChecks (crossingFaults)
import Test.ConnectorClauses (ClauseShape, clauseFragment)
import Test.ConnectorLines (labelLine, linesAt)
import Test.DrawingShapes (labelOf)
import Test.Metrics (advanceIn)

-- | A slot of the level, and, if it has one, the clause hung under one of
-- | its words: its own, on the baseline, or its phrase's object's, on the
-- | phrase's horizontal.
type SlotPlan = { slot ∷ Slot, clause ∷ Maybe Planned }

type Planned = { under ∷ String, shape ∷ ClauseShape }

-- | The level, its baseline drawn, and each anchor a clause hangs from.
type Level = { level ∷ Fragment, anchors ∷ Array Point }

-- | How far apart the points tried for an anchor lie, in units.
anchorStep ∷ Int
anchorStep = 8

-- | How far past the slot's lowest point an anchor's probe reaches, in
-- | steps of (33, 56).
probeBeyond ∷ Int
probeBeyond = 2

-- | The slots side by side on one baseline, the first after nothing, the
-- | second after a subject divider, later ones after an object divider;
-- | refused if a planned clause finds no anchor under its word, never
-- | built without it (review 4, F5).
levelOf ∷ Style → TextMetrics → Array SlotPlan → Either String Level
levelOf style metrics plans = anchoredLevel style metrics plans
  >>= note "a planned clause found no anchor under its word"

-- | As `levelOf`, but `Nothing` when a planned clause finds no anchor
-- | under its word: a level the generated property discards, and counts,
-- | rather than build it with a clause left out (review 4, F5).
anchoredLevel
  ∷ Style → TextMetrics → Array SlotPlan → Either String (Maybe Level)
anchoredLevel style metrics plans = case Array.uncons plans of
  Nothing → Left "no slots"
  Just { head, tail } → do
    found ← traverse (measuredPart style metrics) plans
    traverse (laid head tail) (sequence found)
  where
  laid head tail parts = withBaseline style <<< _.fragment <$> lmap show
    ( lineOf style Primary (measureFrom style parts) (Plain head.slot)
        (after tail)
    )

-- | Each later slot after its divider.
after ∷ Array SlotPlan → Array Continuation
after plans = Array.mapWithIndex continuation plans
  where
  continuation index plan = { divider: dividerAt index, slot: Plain plan.slot }
  dividerAt index
    | index == 0 = SubjectPredicate Primary
    | otherwise = DirectObject Primary

-- | Each slot as measured beforehand, with its pending clause, and no
-- | phrase made ready to pass under another (G4d).
measureFrom ∷ Style → Array Measured → MeasurePart
measureFrom style parts =
  { part: measuredAt, ready: unready, way: Shortcuts }
  where
  measuredAt _ index part =
    maybe (partFragment style Primary part) Right (Array.index parts index)
  unready _ _ _ _ = Nothing

-- | The slot measured, with its clause pending at its anchor if it has
-- | one; `Nothing` if it has one and no anchor under the word is found.
measuredPart
  ∷ Style → TextMetrics → SlotPlan → Either String (Maybe Measured)
measuredPart style metrics plan = do
  measured ← lmap show (partFragment style Primary (Plain plan.slot))
  maybe (pure (Just measured)) (pendingOn style metrics measured) plan.clause

pendingOn
  ∷ Style
  → TextMetrics
  → Measured
  → Planned
  → Either String (Maybe Measured)
pendingOn style metrics measured planned = do
  clause ← clauseFragment style planned.shape
  traverse (hungAt clause)
    (anchorUnder style metrics planned.under measured.fragment)
  where
  fragment = measured.fragment
  hungAt clause anchor = measured { fragment = _ } <$> lmap described
    (withPendingOn style anchor (linesAt anchor fragment) clause fragment)

described ∷ Variant (ConnectorErrors ()) → String
described = show

-- | The leftmost point under the word, on its line, whose connector
-- | crosses nothing of the fragment but that line.
anchorUnder ∷ Style → TextMetrics → String → Fragment → Maybe Point
anchorUnder style metrics word fragment = do
  label ← Array.find isWord (Array.mapMaybe labelOf fragment.primitives)
  advance ← advanceIn metrics word
  steps ← BigInt.toInt (BigInt.fromInt 1 + advance / BigInt.fromInt anchorStep)
  Array.find clear (pointsUnder (lineStart label advance) steps)
  where
  lineStart label advance = labelLine style fragment label advance
  isWord label = label.text == word && label.direction == rightward
  clear point = Array.null
    (crossingFaults metrics (probeFrom style fragment point) drawn)
  drawn = fragment.primitives

-- | Every point tried under the label, on the line its baseline stands
-- | the text gap above.
pointsUnder ∷ Point → Int → Array Point
pointsUnder lineStart steps = Array.mapWithIndex pointAt
  (Array.replicate steps unit)
  where
  pointAt index _ = displace lineStart
    (Offset { x: times index (fromInt anchorStep), y: fromInt 0 })

-- | A connector from the point down the slant past the fragment's lowest
-- | point.
probeFrom ∷ Style → Fragment → Point → Segment
probeFrom style fragment point =
  { from: point
  , to: displace point (Offset { x: times 33 steps, y: times 56 steps })
  , stroke: strokeFor style Connector
  }
  where
  steps =
    divideRoundingUp
      (yOf (maxCorner fragment.bounds) <> negateUnits (yOf point))
      56
      <> fromInt probeBeyond

yOf ∷ Point → Units
yOf (Point point) = point.y

-- | The line with its baseline drawn from its left end to its right, and
-- | its anchors; the ray of each anchor on the baseline carries it, the
-- | line its anchor sits on.
withBaseline ∷ Style → Fragment → Level
withBaseline style fragment =
  { level: drawn { rays = map onBaseline drawn.rays }
  , anchors: map anchorOf drawn.pending
  }
  where
  segment = baselineSegment style fragment
  baseline = baselineOf style segment fragment.anchors
  drawn = overlayAll fragment.anchors
    (NonEmptyArray.cons' fragment [ baseline ])
  anchorOf (Pending pending) = pending.anchor
  onBaseline ray
    | onIt ray = supported ray
    | otherwise = ray
  supported ray = ray { support = ray.support <> baseline.shapes }
  onIt ray = ray.heading == Downward
    && Array.any (startOf ray) baselineAnchors
  startOf ray anchor = ray.start == shearPoint anchor
  baselineAnchors = Array.filter onLine (map anchorOf drawn.pending)
  onLine anchor = not (Array.null (linesAt anchor baseline))

baselineSegment ∷ Style → Fragment → Segment
baselineSegment style fragment =
  { from: fragment.anchors.left
  , to: fragment.anchors.right
  , stroke: strokeFor style Primary
  }

baselineOf ∷ Style → Segment → Anchors → Fragment
baselineOf style segment anchors = unconnected
  { bounds: segmentBounds segment
  , anchors
  , primitives: [ SegmentPrimitive segment ]
  , shapes: [ polygon ]
  , extent: extentOfShapes (settingsOf style).bandHeight [ polygon ]
  , junctions: []
  , crossings: []
  }
  where
  polygon = levelPolygon segment
