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
-- |
-- | A fragment also carries what connectors need (P3-T02a ruling 2; the
-- | design's "Ports and anchors", after Spönemann et al., "Port
-- | Constraints in Hierarchical Layout of Data Flow Diagrams", 2009, and
-- | Schulze et al., "Drawing layered graphs with port constraints",
-- | 2014, adapted to measured subtrees): its ports, where a connector
-- | from outside meets it; its rays and shelf (`Domain.Shear`); and its
-- | pending clauses, each with its anchor. Every move moves them with it,
-- | exactly; Phase 2's fragments have none.
module Domain.Fragment
  ( Anchors
  , Fragment
  , Drawn
  , Pending(..)
  , unconnected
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
  , CornerPoint
  , extentOf
  , lowerBands
  , merge
  , noExtent
  , shiftExtent
  )
import Domain.Geometry (Box, Offset(..), Point, Units, displace)
import Domain.Reserve (fitClear)
import Domain.Primitive (Label, Primitive, Segment)
import Domain.Shear (Ray, ShelfInterval, moveRay, moveShelf)
import Domain.Translation
  ( translatePrimitive
  , translateSegment
  , translateCornerPoint
  , translateLabel
  , translatedBox
  )
import JS.BigInt (BigInt)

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

-- | `shapes` holds the convex polygon, in corner parts, of each shape drawn;
-- | `extent` is their extents merged; `junctions` holds, in tree order,
-- | how many steps down its slant each prepositional phrase drawn turns
-- | into its horizontal, which a later measuring of the same tree may
-- | start from (`Features.Layout.PhraseObject`); `crossings` holds, as
-- | drawn, each dashed line a coordination of modifiers draws with the
-- | stretches of its own conjuncts' slants, the only strokes that line
-- | may cross (`Features.Layout.CoordinationDraw`, P2-T04b ruling 2,
-- | review rounds 2 and 3, F3 and F4); `ports`, `rays`, `shelf` and
-- | `pending` are what connectors need, above.
type Fragment =
  { bounds ∷ Box
  , anchors ∷ Anchors
  , primitives ∷ Array Primitive
  , shapes ∷ Array (Array CornerPoint)
  , extent ∷ Extent
  , junctions ∷ Array Units
  , crossings ∷ Array Crossing
  , ports ∷ Array Point
  , rays ∷ Array Ray
  , shelf ∷ Array ShelfInterval
  , pending ∷ Array Pending
  }

-- | What a fragment draws, without anything connectors need.
type Drawn =
  { bounds ∷ Box
  , anchors ∷ Anchors
  , primitives ∷ Array Primitive
  , shapes ∷ Array (Array CornerPoint)
  , extent ∷ Extent
  , junctions ∷ Array Units
  , crossings ∷ Array Crossing
  }

-- | A clause not yet placed, in its own coordinates, and the anchor, in
-- | the fragment's, its connector will leave from.
newtype Pending = Pending { anchor ∷ Point, clause ∷ Fragment }

derive instance Eq Pending

instance Show Pending where
  show (Pending pending) = "(Pending " <> show pending.anchor <> " "
    <> show pending.clause
    <> ")"

-- | A coordination's dashed line, the stretches of its conjuncts' slants
-- | it crosses, and the conjunctions standing on it, in order from the
-- | left, whose descenders may cross it as a word's cross its line.
type Crossing =
  { line ∷ Segment, slants ∷ Array Segment, labels ∷ Array Label }

-- | A fragment with no ports, rays, shelf or pending clauses.
unconnected ∷ Drawn → Fragment
unconnected drawn =
  { bounds: drawn.bounds
  , anchors: drawn.anchors
  , primitives: drawn.primitives
  , shapes: drawn.shapes
  , extent: drawn.extent
  , junctions: drawn.junctions
  , crossings: drawn.crossings
  , ports: []
  , rays: []
  , shelf: []
  , pending: []
  }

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
extentOfShapes ∷ Units → Array (Array CornerPoint) → Extent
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
  , ports: foldMap _.ports fragments
  , rays: foldMap _.rays fragments
  , shelf: foldMap _.shelf fragments
  , pending: foldMap _.pending fragments
  }

-- | How far along the baseline to move `next` so that, in every band it
-- | shares with `placed`, it starts at least `gap` after `placed` ends
-- | (Kennedy's fit), and never less than `floor`. The floor plays the
-- | part of Kennedy's zero: it keeps each item after the one before when
-- | they share no band. Layout takes it from `marked`, so empty padding,
-- | which occupies no band, never decides a placement. The fit keeps
-- | each side's shapes out of the other's rays and the two sides' shelf
-- | intervals the gap apart (`Domain.Reserve`, P3-T02a rulings 3 and 4).
placement ∷ Units → Units → Fragment → Fragment → Units
placement gap floor placed next = maybe floor (max floor)
  (fitClear gap placed next)

-- | Everything the fragment draws moved by the offset, its extent as it
-- | was.
translated ∷ Offset → Fragment → Fragment
translated offset fragment = fragment
  { bounds = translatedBox offset fragment.bounds
  , anchors =
      { left: move fragment.anchors.left
      , right: move fragment.anchors.right
      , attachments: map move fragment.anchors.attachments
      , marked:
          { first: move fragment.anchors.marked.first
          , last: move fragment.anchors.marked.last
          }
      }
  , primitives = map (translatePrimitive offset) fragment.primitives
  , shapes = map (translateCornerPoint offset) <$> fragment.shapes
  , crossings = map (translateCrossing offset) fragment.crossings
  , ports = map move fragment.ports
  , rays = map (moveRay offset) fragment.rays
  , shelf = map (moveShelf offset) fragment.shelf
  , pending = map movedAnchor fragment.pending
  }
  where
  move point = displace point offset
  movedAnchor (Pending pending) = Pending
    pending { anchor = move pending.anchor }

translateCrossing ∷ Offset → Crossing → Crossing
translateCrossing offset crossing =
  { line: translateSegment offset crossing.line
  , slants: map (translateSegment offset) crossing.slants
  , labels: map (translateLabel offset) crossing.labels
  }
