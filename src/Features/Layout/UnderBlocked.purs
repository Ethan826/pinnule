-- | G4d's blocked steps: the steps down its slant at which a phrase is
-- | passed over by rule, unhung, as it is raised
-- | (`Features.Layout.UnderRaise`). Hanging the phrase at every step in
-- | turn made layout five to eight times slower, so the shapes of its
-- | object and its horizontal, hung at its own step, are moved rigidly
-- | down the slant, one step of the modifier lattice at a time, and every
-- | step at which one of them would meet a shape standing to its right
-- | is passed over. `Features.Layout.Descenders.forbiddenAlong` gives, in
-- | exact integers, the open interval of steps at which one convex shape
-- | so moved meets another along no separating axis; it is used with no
-- | margin, once for each pair of a moving shape and one to its right.
-- |
-- | These steps are passed over by rule. Nothing here claims that
-- | hanging the phrase there would be refused: an object measured lower
-- | down can stand a few units from its rigid copy, so hanging it might
-- | once in a while clear a step this passes over. Nor is the bound kept
-- | from them: where no step serves, the phrase takes the step the scan
-- | settles on, the bound if no other, blocked or not (ruling R26), and
-- | the line's last solve alone decides clearance.
module Features.Layout.UnderBlocked
  ( Blocked
  , blockedBy
  , isBlocked
  ) where

import Prelude

import Domain.Slope (modifierDimensions)

import Data.Array as Array
import Data.Foldable (any)
import Domain.Extent (CornerPoint)
import Domain.Geometry (Units, negateUnits)
import Features.Layout.Descenders (Forbidden, forbiddenAlong)
import Features.Layout.LineMeasure (Rigid)

-- | The phrase's own step, and the open intervals of steps from it, down
-- | the slant, at which its object or horizontal meets a shape to its
-- | right.
type Blocked = { own ∷ Units, forbidden ∷ Array Forbidden }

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
