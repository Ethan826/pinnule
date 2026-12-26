-- | Helpers for the layout rule specs: diagrams built by hand, skipping
-- | the grammar, and the parts of a drawing picked out by shape.
module Test.LayoutDiagrams
  ( clause
  , slotOf
  , plainSlotsOf
  , partBranches
  , segmentsOf
  , labelsOf
  , isLevel
  , isUpright
  , isSlanted
  , isSlantedLabel
  , uprights
  , lastDividerAndWords
  , placementOf
  , farthestSlantedReach
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (maximum)
import Data.Maybe (Maybe(..))
import Domain.Diagram
  ( Port(..)
  , Branch(..)
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Role(..)
  , Slot
  )
import Domain.Geometry (Point(..), toBigInt)
import Domain.Primitive
  ( Drawing
  , Label
  , Primitive(..)
  , Segment
  , cornerSegments
  , polylineSegments
  , rightward
  , directionX
  , directionY
  )
import Domain.TextMetrics (lengthUnits)
import JS.BigInt (BigInt)
import Test.Metrics (advanceIn, referenceMetrics)
import Test.Overlap (TextPlacement, textQuadrilateral)

-- | A clause of the slots given: a subject divider after the first, an
-- | object divider before each further one.
clause ∷ Slot → Slot → Array Slot → Diagram
clause subject predicate objects = ClauseDiagram
  { role: Primary
  , first: Plain subject
  , rest: [ { divider: SubjectPredicate Primary, slot: Plain predicate } ]
      <> map objectOf objects
  }
  where
  objectOf slot = { divider: DirectObject Primary, slot: Plain slot }

-- | The diagram's slots on its baseline that are not forks.
plainSlotsOf ∷ Diagram → Array Slot
plainSlotsOf (ClauseDiagram baseline) = Array.mapMaybe plainSlot
  (Array.cons baseline.first (map _.slot baseline.rest))
  where
  plainSlot part = case part of
    Plain slot → Just slot
    Forked _ → Nothing

-- | What hangs from a part's line: a slot's branches; none counted for a
-- | fork.
partBranches ∷ Part → Array Branch
partBranches part = case part of
  Plain slot → slot.branches
  Forked _ → []

-- | One word with the modifiers hanging from it on slants.
slotOf ∷ String → Array String → Slot
slotOf word modifiers =
  { words: NonEmptyArray.singleton word
  , branches: map slant modifiers
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }
  where
  slant modifier = Slant { role: Secondary, word: modifier, dependents: [] }

-- | Every straight stroke drawn, a corner's two among them.
segmentsOf ∷ Drawing → Array Segment
segmentsOf drawing = Array.concatMap segmentOf drawing.primitives
  where
  segmentOf primitive = case primitive of
    SegmentPrimitive segment → [ segment ]
    CornerPrimitive corner → bothOf (cornerSegments corner)
    PolylinePrimitive path → polylineSegments path
    LabelPrimitive _ → []
    CurvePrimitive _ → []
  bothOf parts = [ parts.first, parts.second ]

labelsOf ∷ Drawing → Array Label
labelsOf drawing = Array.mapMaybe labelOf drawing.primitives
  where
  labelOf primitive = case primitive of
    LabelPrimitive label → Just label
    SegmentPrimitive _ → Nothing
    CornerPrimitive _ → Nothing
    PolylinePrimitive _ → Nothing
    CurvePrimitive _ → Nothing

isLevel ∷ Segment → Boolean
isLevel segment = yOf segment.from == yOf segment.to

isUpright ∷ Segment → Boolean
isUpright segment = xOf segment.from == xOf segment.to

isSlanted ∷ Segment → Boolean
isSlanted segment = not (isLevel segment || isUpright segment)

isSlantedLabel ∷ Label → Boolean
isSlantedLabel label = directionX label.direction == 33
  && directionY label.direction == 56

uprights ∷ Drawing → Array Primitive
uprights drawing = map SegmentPrimitive
  (Array.filter isUpright (segmentsOf drawing))

-- | The last divider and the last horizontal label: the last slot's
-- | divider and words.
lastDividerAndWords ∷ Drawing → Array Primitive
lastDividerAndWords drawing = Array.fromFoldable (Array.last (uprights drawing))
  <> Array.fromFoldable (Array.last levelLabels)
  where
  levelLabels = map LabelPrimitive
    (Array.filter ((_ == rightward) <<< _.direction) (labelsOf drawing))

-- | A label's text placement under the reference metric, which measures
-- | every text.
placementOf ∷ Label → Maybe TextPlacement
placementOf label = placementWith <$> advanceIn referenceMetrics label.text
  where
  placementWith advance =
    { start: label.start
    , direction: label.direction
    , advance
    , above: toBigInt (lengthUnits referenceMetrics.ascent)
    , below: toBigInt (lengthUnits referenceMetrics.descent)
    }

-- | The farthest right, in oracle parts, any slanted label's exact box reaches.
farthestSlantedReach ∷ Drawing → Maybe BigInt
farthestSlantedReach drawing = maximum
  (Array.concatMap rightmost (Array.filter isSlantedLabel (labelsOf drawing)))
  where
  rightmost label = Array.fromFoldable
    (placementOf label >>= textQuadrilateral >>= maximum <<< map _.x)

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y
