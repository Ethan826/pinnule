-- | Stack a fork's conjuncts, reserving each line to the fork's edges
-- | and clearing the other conjuncts' content and rays. If a conjunct
-- | holds coordinated modifiers, measure it where it is drawn.
-- |
-- | A coordination of phrases chooses its depths by extents in bands
-- | fixed to the page, so it must be measured at the
-- | height it is drawn. A conjunct's line is drawn at the height its
-- | stacking gives it, which depends on what the conjunct hangs, which a
-- | coordination in it decides. So a fork that holds one
-- | (`Features.Layout.InPlace`) is measured with every line at the
-- | apex's height, stacked, measured again with each line where that
-- | stacking put it, and stacked again with no line higher than before,
-- | until a stacking puts every line where it was measured: a fixed
-- | point. Each round solves the wall rows and conjunct spans before
-- | stacking. Which bands face a wall depends on the conjunct's position
-- | in the stack and on its height relative to the page bands.
-- |
-- | Bound: measurements repeat at each residue of the band's height.
-- | A whole-band translation shifts the occupied
-- | bands and the line's own band together, so the opening and closing
-- | rows repeat too. Over those residues and both slopes take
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
  , Settled
  , MeasureAt
  , settledConjuncts
  , stackedFrame
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Foldable (maximum)
import Data.Maybe (Maybe(..), fromMaybe, isJust, isNothing)
import Domain.Diagram (Fork, closes)
import Domain.Geometry (Units, fromInt)
import Domain.Slope (Slope)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.ForkArm
  ( ArmLayout
  , StackedFork
  , armStroke
  , printArms
  , stackArms
  , stackDetails
  )
import Features.Layout.ForkFrame
  ( Edges
  , Frame
  , Written
  , edgesOf
  , frameOf
  , gapRooms
  )
import Features.Layout.ForkLabels (Spacing)
import Features.Layout.ForkStack
  ( StackedClear
  , lineHeights
  , stackedClear
  , stackedEvenLast
  , stackedEvenThree
  )
import Features.Layout.ForkSpan (spanOf, stackableWith)
import Features.Layout.ForkLines (Span)
import Features.Layout.Line (Measured)
import Features.Layout.Style (Style)

-- | What the stacking works with: the style, the fork's margins, the
-- | fork, its arm layout, and its gaps' labels.
type Stacking =
  { style ∷ Style
  , arms ∷ ArmLayout
  , spacing ∷ Spacing
  , fork ∷ Fork
  , written ∷ Written
  }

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
  edges = stackEdges stacking spans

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
offsetsOf stacking slope floors conjuncts = offsetsFor printed ordinary slope
  stacking.spacing.hair
  (printed || closes stacking.fork.sides)
  pieces
  where
  printed = printArms stacking.arms
  ordinary = isNothing stacking.written.correlative
  edges = stackEdges stacking (map spanOf conjuncts)
  rooms = roomsFor stacking slope
  pieces = Array.mapWithIndex stackable (NonEmptyArray.toArray conjuncts)
  stackable index conjunct =
    stackableWith stacking.style stacking.fork edges conjunct
      (atIndex rooms index)
      (atIndex floors index)

roomsFor ∷ Stacking → Slope → Array Units
roomsFor stacking slope =
  if printArms stacking.arms && isNothing stacking.written.correlative then
    map (const largest) rooms
  else rooms
  where
  rooms = gapRooms slope stacking.spacing lightArm stacking.written
  lightArm = armStroke stacking.style stacking.arms
  largest = fromMaybe mempty (maximum rooms)

atIndex ∷ Array Units → Int → Units
atIndex items index = fromMaybe mempty (Array.index items index)

offsetsFor
  ∷ Boolean
  → Boolean
  → Slope
  → Units
  → Boolean
  → Array StackedClear
  → Array Units
offsetsFor printed ordinary slope hair even pieces = case pieces of
  [ first, middle, last ] | printed && ordinary →
    stackedEvenThree slope hair first middle last
  _ → sequential slope hair pieces
  where
  sequential = if even then stackedEvenLast else stackedClear

stackEdges ∷ Stacking → NonEmptyArray Span → Edges
stackEdges stacking = edgesOf stacking.spacing stacking.fork.sides
  { printed: printArms stacking.arms
  , correlative: isJust stacking.written.correlative
  }
