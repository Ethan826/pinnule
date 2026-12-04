-- | A measured piece of a diagram with its own origin (T03 ruling 6): the
-- | box holding everything it draws, its anchors, its primitives, the
-- | exact polygon of each shape it draws, and its extent
-- | (`Domain.Extent`), what those shapes occupy band by band. Fragments
-- | are moved along the baseline (`shift`), or lowered with their extent
-- | built anew from their shapes in the bands they then occupy (`lower`,
-- | P2-T03 ruling 5), and joined only by drawing them where they stand
-- | (`overlayAll`); `placement` finds where along the baseline the next
-- | one goes, by Kennedy's fit of their extents. There is no `Semigroup`
-- | instance: placement takes a gap and a floor.
module Domain.Fragment
  ( Anchors
  , Fragment
  , shift
  , Crossing
  , lower
  , lowerByBands
  , movedWith
  , extentOfShapes
  , overlayAll
  , placement
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (foldMap, foldl)
import Data.Maybe (maybe)
import Domain.Extent
  ( Extent
  , TenthPoint
  , extentOf
  , fit
  , lowerBands
  , merge
  , noExtent
  , shiftExtent
  )
import Domain.Geometry
  ( Box
  , Offset(..)
  , Point
  , Units
  , boxOf
  , displace
  , maxCorner
  , minCorner
  , toBigInt
  )
import Domain.Primitive (Corner, Curve, Label, Primitive(..), Segment)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | The ends of a fragment's stretch of baseline, the points where its
-- | branches attach, and the first and last of what stands on the line
-- | (`marked`: the ends of its words and its attachment points, never
-- | the empty padding of its stretch), in its own coordinates.
type Anchors =
  { left ∷ Point
  , right ∷ Point
  , attachments ∷ Array Point
  , marked ∷ { first ∷ Point, last ∷ Point }
  }

-- | `shapes` holds the convex polygon, in tenths, of each shape drawn;
-- | `extent` is their extents merged; `junctions` holds, in tree order,
-- | how many steps down its slant each prepositional phrase drawn turns
-- | into its horizontal, which a later measuring of the same tree may
-- | start from (`Features.Layout.PhraseObject`); `crossings` holds, as
-- | drawn, each dotted line a coordination of modifiers draws with the
-- | stretches of its own conjuncts' slants, the only strokes that line
-- | may cross (`Features.Layout.CoordinationDraw`, P2-T04b ruling 2,
-- | review rounds 2 and 3, F3 and F4).
type Fragment =
  { bounds ∷ Box
  , anchors ∷ Anchors
  , primitives ∷ Array Primitive
  , shapes ∷ Array (Array TenthPoint)
  , extent ∷ Extent
  , junctions ∷ Array Units
  , crossings ∷ Array Crossing
  }

-- | A coordination's dotted line and the stretches of its conjuncts'
-- | slants it crosses.
type Crossing = { line ∷ Segment, slants ∷ Array Segment }

tenthsPerUnit ∷ BigInt
tenthsPerUnit = BigInt.fromInt 10

-- | The fragment moved along the baseline by a distance, its extent with
-- | it: a whole number of units along x leaves every band's interval
-- | exact.
shift ∷ Units → Fragment → Fragment
shift distance fragment = (translated offset fragment)
  { extent = shiftExtent distance fragment.extent }
  where
  offset = Offset { x: distance, y: mempty }

-- | The fragment lowered by a distance, its extent built anew, in bands
-- | of the height given, from its shapes where they then stand, each in
-- | the bands it occupies there (P2-T03 ruling 5). Nothing is measured
-- | again.
lower ∷ Units → Units → Fragment → Fragment
lower height distance fragment =
  moved { extent = extentOfShapes height moved.shapes }
  where
  moved = translated (Offset { x: mempty, y: distance }) fragment

-- | The fragment moved by the offset, whose y is `bands` times the band
-- | height, and whose x is a whole number of units, its extent moved with
-- | it band for band (`lowerBands`): every interval is as exact as it
-- | was, and nothing is measured or built again (owner ruling R2,
-- | P2-T04b review round 3).
lowerByBands ∷ BigInt → Offset → Fragment → Fragment
lowerByBands bands offset@(Offset along) fragment = movedWith offset extent
  fragment
  where
  extent = lowerBands bands (shiftExtent along.x fragment.extent)

-- | The fragment moved by the offset, its extent the one given, already
-- | built where its shapes then stand.
movedWith ∷ Offset → Extent → Fragment → Fragment
movedWith offset extent fragment = (translated offset fragment)
  { extent = extent }

-- | The merged extent of the shapes, in bands of the height given.
extentOfShapes ∷ Units → Array (Array TenthPoint) → Extent
extentOfShapes height shapes =
  foldl merge noExtent (map (extentOf height) shapes)

-- | The fragments drawn where they stand, in order, with the given
-- | anchors: the bounds of all of them, their primitives and shapes in
-- | turn, and their extents merged.
overlayAll ∷ Anchors → NonEmptyArray Fragment → Fragment
overlayAll anchors fragments =
  { bounds: NonEmptyArray.foldl1 append (map _.bounds fragments)
  , anchors
  , primitives: foldMap _.primitives fragments
  , shapes: foldMap _.shapes fragments
  , extent: NonEmptyArray.foldl1 merge (map _.extent fragments)
  , junctions: foldMap _.junctions fragments
  , crossings: foldMap _.crossings fragments
  }

-- | How far along the baseline to move `next` so that, in every band it
-- | shares with `placed`, it starts at least `gap` after `placed` ends
-- | (Kennedy's fit), and never less than `floor`. The floor plays the
-- | part of Kennedy's zero: it keeps each item after the one before when
-- | they share no band. Layout takes it from `marked`, so empty padding,
-- | which occupies no band, never decides a placement.
placement ∷ Units → Units → Fragment → Fragment → Units
placement gap floor placed next = maybe floor (max floor)
  (fit gap placed.extent next.extent)

-- | Everything the fragment draws moved by the offset, its extent as it
-- | was.
translated ∷ Offset → Fragment → Fragment
translated offset fragment =
  { bounds: translatedBox offset fragment.bounds
  , anchors:
      { left: move fragment.anchors.left
      , right: move fragment.anchors.right
      , attachments: map move fragment.anchors.attachments
      , marked:
          { first: move fragment.anchors.marked.first
          , last: move fragment.anchors.marked.last
          }
      }
  , primitives: map (translatePrimitive offset) fragment.primitives
  , shapes: map (map (translateTenths offset)) fragment.shapes
  , extent: fragment.extent
  , junctions: fragment.junctions
  , crossings: map (translateCrossing offset) fragment.crossings
  }
  where
  move point = displace point offset

translateCrossing ∷ Offset → Crossing → Crossing
translateCrossing offset crossing =
  { line: translateSegment offset crossing.line
  , slants: map (translateSegment offset) crossing.slants
  }

translatedBox ∷ Offset → Box → Box
translatedBox offset box =
  boxOf (displace (minCorner box) offset) (displace (maxCorner box) offset)

-- | A point in tenths moved by the offset, which is in units.
translateTenths ∷ Offset → TenthPoint → TenthPoint
translateTenths (Offset offset) point =
  { x: point.x + inTenths offset.x, y: point.y + inTenths offset.y }
  where
  inTenths units = toBigInt units * tenthsPerUnit

translatePrimitive ∷ Offset → Primitive → Primitive
translatePrimitive offset primitive = case primitive of
  SegmentPrimitive segment → SegmentPrimitive (translateSegment offset segment)
  CornerPrimitive corner → CornerPrimitive (translateCorner offset corner)
  LabelPrimitive label → LabelPrimitive (translateLabel offset label)
  CurvePrimitive curve → CurvePrimitive (translateCurve offset curve)

translateCurve ∷ Offset → Curve → Curve
translateCurve offset curve = curve
  { from = displace curve.from offset
  , control = displace curve.control offset
  , to = displace curve.to offset
  }

translateCorner ∷ Offset → Corner → Corner
translateCorner offset corner = corner
  { from = displace corner.from offset
  , corner = displace corner.corner offset
  , to = displace corner.to offset
  }

translateSegment ∷ Offset → Segment → Segment
translateSegment offset segment = segment
  { from = displace segment.from offset, to = displace segment.to offset }

translateLabel ∷ Offset → Label → Label
translateLabel offset label = label { start = displace label.start offset }
