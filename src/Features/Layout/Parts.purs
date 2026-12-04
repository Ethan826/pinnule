-- | A part of a line measured as the caller (`Features.Layout.Branch`)
-- | measures slots and forks: a slot, with a compound appositive or
-- | without (`Features.Layout.Apposed`), or a fork
-- | (`Features.Layout.ForkPlaced`), as a line's measuring with the
-- | stretches it leaves undrawn, or as a slot's parts.
module Features.Layout.Parts
  ( partMeasured
  , partMeasuredAt
  , partAt
  ) where

import Prelude

import Data.Either (Either)
import Domain.Diagram (Fork, Part(..))
import Domain.Geometry (Offset(..), Point(..), Units, fromInt)
import Features.Layout.Apposed (SlotMeasures, apposedLine, slotWithGaps)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Fork (ForkParts)
import Features.Layout.ForkPlaced (forkLine, forkLowered)
import Features.Layout.Line (Measured)
import Features.Layout.Slot (SlotParts, movedSlot)

origin ∷ Point
origin = Point { x: fromInt 0, y: fromInt 0 }

-- | A part on a line at y = 0 from the origin: a slot, or a fork.
partMeasured ∷ SlotMeasures → Part → Either LayoutFailure Measured
partMeasured measures part = case part of
  Plain slot → apposedLine (slotWithGaps measures origin slot)
  Forked fork → forkLine (forkAtOrigin measures fork)

-- | A part on a line at the height given from x = 0, as a fork that
-- | holds coordinated modifiers measures its conjuncts' lines where they
-- | are drawn (`Features.Layout.ForkPlaced`): a slot measured there, or a
-- | fork measured there and lowered there, its extent built anew.
partMeasuredAt
  ∷ SlotMeasures → Units → Part → Either LayoutFailure Measured
partMeasuredAt measures height part = case part of
  Plain slot → apposedLine (slotWithGaps measures at slot)
  Forked fork → forkLowered measures.style height
    (measures.fork measures.precision height fork)
  where
  at = Point { x: fromInt 0, y: height }

-- | A part whose line's left end is the point, as a slot's parts: a
-- | slot measured there, or a fork measured at the origin and moved
-- | there, its extents built anew where it then stands.
partAt ∷ SlotMeasures → Point → Part → Either LayoutFailure SlotParts
partAt measures at part = case part of
  Plain slot → partsOnly (slotWithGaps measures at slot)
  Forked fork → forkMovedTo measures at fork

-- | A fork with its apex at the origin, measured at the precision given.
forkAtOrigin ∷ SlotMeasures → Fork → Either LayoutFailure ForkParts
forkAtOrigin measures fork = measures.fork measures.precision (fromInt 0) fork

-- | A fork measured with its apex at the origin, or at the point's
-- | height if it holds coordinated modifiers, and moved to the point.
forkMovedTo
  ∷ SlotMeasures → Point → Fork → Either LayoutFailure SlotParts
forkMovedTo measures (Point point) fork =
  movedTo <$> measures.fork measures.precision point.y fork
  where
  movedTo found = movedSlot measures.style (Offset point) found.parts

-- | The slot's parts, without the stretches it leaves undrawn.
partsOnly
  ∷ ∀ r
  . Either LayoutFailure { parts ∷ SlotParts | r }
  → Either LayoutFailure SlotParts
partsOnly found = _.parts <$> found
