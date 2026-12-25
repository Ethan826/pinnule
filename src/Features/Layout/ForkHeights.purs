-- | Where a fork's conjunct lines stand (P2-T04 ruling 4), stacked by
-- | `Features.Layout.ForkStack` with their lines reserved as strips to
-- | the fork's edges, each clear of the rays of the others, strips
-- | included (P3-T02a ruling 3), and, for a fork that holds coordinated
-- | modifiers,
-- | each conjunct measured with its line where it is drawn (P2-T04b
-- | review round 4, F2).
-- |
-- | A coordination of phrases chooses its depths by extents in bands
-- | fixed to the page (owner ruling R1), so it must be measured at the
-- | height it is drawn. A conjunct's line is drawn at the height its
-- | stacking gives it, which depends on what the conjunct hangs, which a
-- | coordination in it decides. So a fork that holds one
-- | (`Features.Layout.InPlace`) is measured with every line at the
-- | apex's height, stacked, measured again with each line where that
-- | stacking put it, and stacked again with no line higher than before,
-- | until a stacking puts every line where it was measured: a fixed
-- | point. Each round solves the closing spans before stacking, and
-- | the constant label rooms include the arm clearances (G2e1 R10).
-- |
-- | Bound: no offset decreases from one round to the next, and every
-- | round but the last raises one by a unit at least. A conjunct measured
-- | with its line a whole band lower is the one measured above it,
-- | lowered (the premise of owner ruling R2), so each conjunct has at
-- | most as many measurings as a band has units, each reaching a finite
-- | depth below its line; no offset exceeds the sum of the greatest of
-- | those depths over the conjuncts, their rooms and the gaps between
-- | them, so the rounds are finitely many. A fork that holds none is
-- | measured once, every line at the apex's height, as before.
module Features.Layout.ForkHeights
  ( Stacking
  , Written
  , Settled
  , MeasureAt
  , settledConjuncts
  , stackedFrame
  , spanOf
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Foldable (foldl, maximum, minimum)
import Data.Maybe (Maybe, fromMaybe, isJust)
import Domain.Diagram (Fork, closes)
import Domain.Extent (CornerPoint, bandsOf, columnsOf, merge, noExtent)
import Domain.Geometry (Point(..), Units, fromInt)
import Domain.Slope (Slope)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.ForkFrame
  ( Edges
  , Frame
  , Span
  , edgesOf
  , frameOf
  , gapRooms
  , stripOf
  )
import Features.Layout.ForkLabels (Label, Spacing)
import Features.Layout.ForkStack
  ( StackedClear
  , lineHeights
  , stackedClear
  , stackedClosing
  )
import Features.Layout.Line (Measured)
import Features.Layout.StrokePolygon (levelPolygon)
import Features.Layout.Style (Style, settingsOf, strokeFor)

-- | What the stacking works with: the style, the fork's margins, the
-- | fork, its arm slope, and its gaps' labels.
type Stacking =
  { style ∷ Style
  , slope ∷ Slope
  , spacing ∷ Spacing
  , fork ∷ Fork
  , written ∷ Written
  }

-- | What the gaps are labeled with.
type Written = { joiners ∷ Array Label, correlative ∷ Maybe Label }

-- | The conjuncts as measured, and the least offset each line may take,
-- | at which the stacking puts it.
type Settled =
  { floors ∷ Array Units, conjuncts ∷ NonEmptyArray Measured, rounds ∷ Int }

-- | Every conjunct measured with its line at the height given for it
-- | from the apex, each fragment then given with its line at y = 0.
type MeasureAt = Array Units → Either LayoutFailure (NonEmptyArray Measured)

-- | The conjuncts as measured with every line at the apex's height, and
-- | for a fork that holds coordinated modifiers, measured again where
-- | each stacking puts their lines until it puts each where it was
-- | measured.
settledConjuncts
  ∷ Stacking
  → Boolean
  → MeasureAt
  → NonEmptyArray Measured
  → Either LayoutFailure Settled
settledConjuncts stacking inPlace measureAt measured =
  if inPlace then settledFrom stacking measureAt 1 level measured
  else settledAt 1 level measured
  where
  level = map (const (fromInt 0)) (NonEmptyArray.toArray measured)

-- | The frame of the settled conjuncts.
stackedFrame ∷ Stacking → Settled → Frame
stackedFrame stacking settled =
  frameOf stacking.slope stacking.spacing stacking.fork.sides edges spans
    (offsetsOf stacking settled.floors settled.conjuncts)
    stacking.written
  where
  spans = map spanOf settled.conjuncts
  edges = edgesOf stacking.spacing stacking.fork.sides
    (isJust stacking.written.correlative)
    spans

-- | A conjunct across: its line's end, the least and greatest x its
-- | extent occupies, its line's ends where it occupies nothing, and the
-- | stretches of its line it leaves undrawn.
spanOf ∷ Measured → Span
spanOf conjunct =
  { end
  , low: fromMaybe (fromInt 0) (minimum lefts)
  , high: fromMaybe end (maximum rights)
  , gaps: conjunct.gaps
  }
  where
  Point right = conjunct.fragment.anchors.right
  end = right.x
  bands = bandsOf conjunct.fragment.extent
  lefts = map _.interval.left bands
  rights = map _.interval.right bands

-- | The conjuncts stacked no higher than the floors: settled if the
-- | stacking puts every line at its floor, where it was measured, or
-- | else measured again where it puts them, and stacked from there. The
-- | conjuncts given are measured where the floors put their lines, as
-- | the first, all at the apex's height, are where all floors are 0.
settledFrom
  ∷ Stacking
  → MeasureAt
  → Int
  → Array Units
  → NonEmptyArray Measured
  → Either LayoutFailure Settled
settledFrom stacking measureAt rounds floors measured =
  if offsets == floors then settledAt rounds floors measured
  else measuredAgain stacking measureAt next offsets
  where
  offsets = offsetsOf stacking floors measured
  next = rounds + 1

-- | The conjuncts measured where the offsets put their lines, and settled
-- | from there.
measuredAgain
  ∷ Stacking → MeasureAt → Int → Array Units → Either LayoutFailure Settled
measuredAgain stacking measureAt rounds offsets =
  measureAt (lineHeights stacking.slope offsets)
    >>= settledFrom stacking measureAt rounds offsets

-- | The conjuncts settled with their lines at the floors.
settledAt
  ∷ Int → Array Units → NonEmptyArray Measured → Either LayoutFailure Settled
settledAt rounds floors measured = Right { floors, conjuncts: measured, rounds }

-- | Each conjunct's offset below the first, stacked no higher than its
-- | floor.
offsetsOf ∷ Stacking → Array Units → NonEmptyArray Measured → Array Units
offsetsOf stacking floors conjuncts = stack stacking.slope spacing.hair
  (Array.mapWithIndex stackable (NonEmptyArray.toArray conjuncts))
  where
  spacing = stacking.spacing
  written = stacking.written
  sides = stacking.fork.sides
  stack = if closes sides then stackedClosing else stackedClear
  edges = edgesOf spacing sides (isJust written.correlative)
    (map spanOf conjuncts)
  rooms = gapRooms stacking.slope spacing sides written.joiners
    written.correlative
  stackable index conjunct =
    stackableWith stacking edges conjunct (atIndex rooms index)
      (atIndex floors index)
  atIndex items index = fromMaybe (fromInt 0) (Array.index items index)

-- | A conjunct to stack: its shapes, its line reserved as a strip, in
-- | columns, the room below it, its floor, and what it reserves.
stackableWith ∷ Stacking → Edges → Measured → Units → Units → StackedClear
stackableWith stacking edges conjunct room least =
  { columns: foldl merge noExtent (map (columnsOf height) shapes)
  , room
  , least
  , reserved:
      { shapes, rays: conjunct.fragment.rays, shelf: conjunct.fragment.shelf }
  }
  where
  height = (settingsOf stacking.style).bandHeight
  shapes = shapesWith stacking.style stacking.fork edges conjunct

-- | A conjunct's shapes, its line reserved as a strip.
shapesWith ∷ Style → Fork → Edges → Measured → Array (Array CornerPoint)
shapesWith style fork edges conjunct = Array.snoc conjunct.fragment.shapes
  ( levelPolygon
      { from: Point { x: reserved.from, y: fromInt 0 }
      , to: Point { x: reserved.to, y: fromInt 0 }
      , stroke: strokeFor style fork.role
      }
  )
  where
  reserved = stripOf fork.sides edges (spanOf conjunct)
