-- | G4d's blocked steps: the steps down its slant at which a phrase is
-- | passed over by rule, unhung, as it is raised
-- | (`Features.Layout.UnderRaise`). Hanging the phrase at every step in
-- | turn made layout five to eight times slower, so the shapes of its
-- | object and its horizontal, hung at its own step, are moved rigidly
-- | down the slant, one step of the modifier lattice at a time, and a
-- | step is passed over by either of two tests of them against what
-- | stands to their right.
-- |
-- | By the exact shapes, with no margin: every step at which one of them
-- | would meet a shape to its right. `Features.Layout.Descenders`'
-- | `forbiddenAlong` gives, in exact integers, the open interval of steps
-- | at which one convex shape so moved meets another along no separating
-- | axis; it is used once for each pair of a moving shape and one to its
-- | right (`blockedBy`, `isBlocked`).
-- |
-- | By the bands, with the hair (ruling R32): every step at which the
-- | merged extent of the shapes so moved, measured in bands of the
-- | style's band height, needs some further distance by Kennedy's fit,
-- | an em / 16 apart, against the extent of something to its right
-- | (`bandsBlock`). A band holds all of a shape that reaches into it, so
-- | this can pass over a step at which the exact shapes no longer meet.
-- |
-- | These steps are passed over by rule, the plain way as by the
-- | shortcuts. Nothing here claims that hanging the phrase there would
-- | be refused: an object measured lower down can stand a few units from
-- | its rigid copy, so hanging it might once in a while clear a step this
-- | passes over. Nor is the bound kept from them: where no step serves,
-- | the phrase takes the step the scan settles on, the bound if no other,
-- | blocked or not (ruling R26), and the line's last solve alone decides
-- | clearance.
module Features.Layout.UnderBlocked
  ( Blocked
  , Banded
  , blockedBy
  , isBlocked
  , bandsBlock
  ) where

import Prelude

import Domain.Slope (modifierDimensions)

import Data.Array as Array
import Data.Foldable (any)
import Data.Maybe (maybe)
import Domain.Extent (CornerPoint, Extent, fit)
import Domain.Fragment (extentOfShapes)
import Domain.Geometry (Offset(..), Units, negateUnits, times)
import Domain.Translation (translateCornerPoint)
import Features.Layout.Descenders (Forbidden, forbiddenAlong)
import Features.Layout.LineMeasure (Rigid)

-- | The phrase's own step, and the open intervals of steps from it, down
-- | the slant, at which its object or horizontal meets a shape to its
-- | right.
type Blocked = { own ∷ Units, forbidden ∷ Array Forbidden }

-- | What the bands test measures: the hair, the height of a band, the
-- | rigid shapes where they stand at their own step, and the extents of
-- | what stands to their right.
type Banded =
  { hair ∷ Units, bandHeight ∷ Units, rigid ∷ Rigid, right ∷ Array Extent }

-- | One step down the modifier lattice, in whole units.
slantStep ∷ { x ∷ Int, y ∷ Int }
slantStep = { x: modifierDimensions.run, y: modifierDimensions.fall }

-- | No margin: shapes that touch do not meet.
noMargin ∷ Units
noMargin = mempty

-- | The steps the rigid shapes, moved down the slant, block among the
-- | shapes given.
blockedBy ∷ Rigid → Array (Array CornerPoint) → Blocked
blockedBy rigid fixed = { own: rigid.step, forbidden }
  where
  forbidden = Array.catMaybes do
    moving ← rigid.shapes
    standing ← fixed
    pure (forbiddenAlong slantStep noMargin moving standing)

-- | Whether the step lies strictly inside an interval, counted from the
-- | phrase's own step.
isBlocked ∷ Blocked → Units → Boolean
isBlocked blocked step = any holds blocked.forbidden
  where
  down = step <> negateUnits blocked.own
  holds interval = interval.after < down && down < interval.before

-- | Whether the rigid shapes, moved down the slant to the step and
-- | measured in bands, need some further distance, the hair apart,
-- | against an extent to their right.
bandsBlock ∷ Banded → Units → Boolean
bandsBlock banded step = any needsFurther banded.right
  where
  down = step <> negateUnits banded.rigid.step
  offset = Offset { x: times slantStep.x down, y: times slantStep.y down }
  moved = map (map (translateCornerPoint offset)) banded.rigid.shapes
  extent = extentOfShapes banded.bandHeight moved
  needsFurther standing = maybe false (_ > mempty)
    (fit banded.hair extent standing)
