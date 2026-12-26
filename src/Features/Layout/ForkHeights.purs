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
-- | point. Each round solves the closing spans before stacking.
-- |
-- | Bound: measurements repeat at each residue of the band's height
-- | (P2-T04b review 4, R2). Over those residues and both slopes take
-- | the greatest pairwise column fit, room and ray bound. A sequential
-- | stack takes at most that much more for every next line, plus less
-- | than two falls for its last line. A three-line stack's gap takes at
-- | most that same pairwise bound rounded up to a fall. Its third line
-- | goes twice as far. Retaining floors cannot raise these bounds on
-- | the same lattice. At the single slope change, include the gentle
-- | stack's bound as a floor before rounding on the steep lattice.
-- | Each unsettled round increases some offset, so the rounds end.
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
import Data.Maybe (Maybe(..), fromMaybe, isJust, isNothing)
import Domain.Diagram (Fork, closes)
import Domain.Extent (CornerPoint, bandsOf, columnsOf, merge, noExtent)
import Domain.Geometry (Point(..), Units, fromInt)
import Domain.Slope (Slope)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.ForkArm
  ( ArmLayout(..)
  , StackedFork
  , armStroke
  , stackArms
  , stackDetails
  )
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
  , stackedEvenThree
  )
import Features.Layout.Line (Measured)
import Features.Layout.StrokePolygon (levelPolygon)
import Features.Layout.Style (Style, settingsOf, strokeFor)

-- | What the stacking works with: the style, the fork's margins, the
-- | fork, its arm layout, and its gaps' labels.
type Stacking =
  { style ∷ Style
  , arms ∷ ArmLayout
  , spacing ∷ Spacing
  , fork ∷ Fork
  , written ∷ Written
  }

-- | What the gaps are labeled with.
type Written = { joiners ∷ Array Label, correlative ∷ Maybe Label }

-- | The measured conjuncts, the last stacking's slope and offsets, and
-- | the number of rounds so far. The offsets are floors for the next round.
type Settled =
  { stack ∷ StackedFork, conjuncts ∷ NonEmptyArray Measured, rounds ∷ Int }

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
  if inPlace then settledFrom stacking measureAt level first else first
  where
  first = pure (fittedAt stacking 1 Nothing measured)
  level = map (const (fromInt 0)) (NonEmptyArray.toArray measured)

-- | The frame of the settled conjuncts.
stackedFrame ∷ Stacking → Settled → Frame
stackedFrame stacking settled =
  frameOf settled.stack (armStroke stacking.style stacking.arms)
    stacking.spacing
    stacking.fork.sides
    edges
    spans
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

-- | Remeasure at the fitted heights until no line moves.
settledFrom
  ∷ Stacking
  → MeasureAt
  → Array Units
  → Either LayoutFailure Settled
  → Either LayoutFailure Settled
settledFrom stacking measureAt floors result = case result of
  Right next | (stackDetails next.stack).offsets /= floors →
    settledFrom stacking measureAt offsets measured
    where
    { slope, offsets } = stackDetails next.stack
    measured = fittedAt stacking (next.rounds + 1) (Just next.stack)
      <$> measureAt (lineHeights slope offsets)
  settled → settled

fittedAt
  ∷ Stacking → Int → Maybe StackedFork → NonEmptyArray Measured → Settled
fittedAt stacking rounds previous conjuncts =
  { stack: stackArms stacking.style stacking.arms fit previous
  , conjuncts
  , rounds
  }
  where
  fit slope floors = offsetsOf stacking slope floors conjuncts

-- | Each offset below the first, stacked no higher than its floor.
offsetsOf
  ∷ Stacking → Slope → Array Units → NonEmptyArray Measured → Array Units
offsetsOf stacking slope floors conjuncts =
  offsetsFor stacking.arms (isNothing written.correlative) slope spacing.hair
    (closes sides)
    pieces
  where
  spacing = stacking.spacing
  written = stacking.written
  sides = stacking.fork.sides
  edges = edgesOf spacing sides (isJust written.correlative)
    (map spanOf conjuncts)
  rooms = roomsFor stacking slope
  pieces = Array.mapWithIndex stackable (NonEmptyArray.toArray conjuncts)
  stackable index conjunct =
    stackableWith stacking edges conjunct (atIndex rooms index)
      (atIndex floors index)

roomsFor ∷ Stacking → Slope → Array Units
roomsFor stacking slope = case stacking.arms, stacking.written.correlative of
  ClosingArms, Nothing → map (const largest) rooms
  _, _ → rooms
  where
  rooms = gapRooms slope stacking.spacing lightArm stacking.written
  lightArm = armStroke stacking.style stacking.arms
  largest = fromMaybe mempty (maximum rooms)

atIndex ∷ Array Units → Int → Units
atIndex items index = fromMaybe mempty (Array.index items index)

offsetsFor
  ∷ ArmLayout
  → Boolean
  → Slope
  → Units
  → Boolean
  → Array StackedClear
  → Array Units
offsetsFor layout ordinary slope hair closing pieces = case layout, pieces of
  ClosingArms, [ first, middle, last ] | ordinary →
    stackedEvenThree slope hair first middle last
  _, _ → sequential slope hair pieces
  where
  sequential = if closing then stackedClosing else stackedClear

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
