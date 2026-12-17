-- | The descenders a phrase's first adverb must clear as its offset is
-- | searched (`Features.Layout.AdverbOffset`; P2-T04d rulings 3 to 5).
-- | At m = 0 the adverb's slants hang from the horizontal, all of a
-- | coordination's upper slants among them, so they must keep an em / 16
-- | from the descender boxes of the object's words standing there. The
-- | adverb moves whole, across the slant, and the object moves right as what
-- | hangs from the slant makes it (`Features.Layout.PhraseParts`), so at
-- | each m the boxes are taken where the object is drawn with the adverb
-- | at m. Each box forbids an open interval of m
-- | (`Features.Layout.Descenders`, `forbiddenAlong`), and m is clear when
-- | it lies in none of those taken at m.
-- |
-- | A box's heights do not depend on m: the object moves only along the
-- | line. So from the least m that puts the top of every slant the margin
-- | below the bottom of every box, measured upright, no box forbids any
-- | step, and the search need look no further for the descenders' sake.
-- |
-- | When the object stands still whatever hangs from the slant
-- | (`Features.Layout.PhraseParts`, `objectStaysPut`), its boxes are the
-- | same at every m, so the intervals they forbid are known before the
-- | search, which skips each whole run of them as ruling 5's interval
-- | search does (`Features.Layout.Descenders`, `leastClear`).
module Features.Layout.AdverbDescenders
  ( descendersClearAt
  , adverbSlants
  , pastBoxes
  , skippedRuns
  , stepsToCover
  ) where

import Prelude

import Domain.Slope (modifierDimensions, cornerPartsPerUnit)

import Data.Array as Array
import Data.Either (Either(..))
import Data.Foldable (maximum, minimum)
import Data.Maybe (maybe)
import Domain.Extent (CornerPoint)
import Domain.Fragment (Fragment)
import Domain.Geometry (Point(..), Units, fromBigInt, toBigInt)
import Features.Layout.AdverbPlacing (Placing)
import Features.Layout.Descenders (Forbidden, forbiddenAlong, hangingSlants)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.StrokePolygon (slantPolygon)
import Features.Layout.Style (settingsOf, sixteenthOfEm)

import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | One step of the offset, at right angles to the slants.
offAxis ∷ { x ∷ Int, y ∷ Int }
offAxis = { x: negate modifierDimensions.fall, y: modifierDimensions.run }

-- | Whether no box of the object's words, where the object is drawn with
-- | the fragments given hung, forbids the steps to the slants, given as
-- | they hang at m = 0.
descendersClearAt
  ∷ Placing
  → Array (Array CornerPoint)
  → Units
  → Array Fragment
  → Either LayoutFailure Boolean
descendersClearAt placing slants steps fragments
  | Array.null slants = Right true
  | otherwise = boxesAllow placing slants steps fragments

-- | The adverb's slants hanging from the horizontal when it hangs at the
-- | junction as the fragments given: every one, so that a coordination's
-- | later upper slants count with its first (P2-T04d ruling 5).
adverbSlants ∷ Placing → Array Fragment → Array (Array CornerPoint)
adverbSlants placing fragments = map slantPolygon
  ( hangingSlants (yOfPoint placing.junction)
      (Array.concatMap _.primitives fragments)
  )

-- | The last step, or past it the least step that puts the top of every
-- | slant an em / 16 below the bottom of every box, measured upright:
-- | from there no box forbids a step.
pastBoxes
  ∷ Placing
  → Array (Array CornerPoint)
  → Array (Array CornerPoint)
  → Units
  → Units
pastBoxes placing slants boxes last = maybe last (max last) clearBelow
  where
  margin = toBigInt (sixteenthOfEm (settingsOf placing.style))
    * cornerPartsPerUnit
  clearBelow = ado
    top ← minimum (map _.y (Array.concat slants))
    bottom ← maximum (map _.y (Array.concat boxes))
    in fromBigInt (stepsToCover (bottom + margin - top))

-- | The runs of steps the boxes forbid the search to skip whole: when the
-- | object stands still its boxes are the same at every step, and each
-- | run is the open interval a box forbids a slant. Otherwise none, and
-- | the search goes a step at a time, since the boxes move with the step
-- | and no run found at one step is known to hold at the next.
skippedRuns
  ∷ Placing
  → Array (Array CornerPoint)
  → Array (Array CornerPoint)
  → Array Forbidden
skippedRuns placing slants boxes
  | placing.objectStill = forbiddenSteps placing slants boxes
  | otherwise = []

-- | The least whole number of steps, each dropping by the slant's run, that
-- | cover a height
-- | in corner parts; none for a height of none or less.
stepsToCover ∷ BigInt → BigInt
stepsToCover height = max zero ((height + perStep - one) / perStep)
  where
  perStep = BigInt.fromInt modifierDimensions.run * cornerPartsPerUnit

-- | Whether no box of the object's words, where the object is drawn with
-- | the fragments given hung, forbids the steps to any of the slants.
boxesAllow
  ∷ Placing
  → Array (Array CornerPoint)
  → Units
  → Array Fragment
  → Either LayoutFailure Boolean
boxesAllow placing slants steps fragments =
  allowedBy placing slants steps <$> placing.boxesFor fragments

-- | Whether no box forbids the steps to any of the slants.
allowedBy
  ∷ Placing
  → Array (Array CornerPoint)
  → Units
  → Array (Array CornerPoint)
  → Boolean
allowedBy placing slants steps boxes =
  not (Array.any (holds steps) (forbiddenSteps placing slants boxes))

-- | The steps each box forbids each slant, as open intervals.
forbiddenSteps
  ∷ Placing
  → Array (Array CornerPoint)
  → Array (Array CornerPoint)
  → Array Forbidden
forbiddenSteps placing slants boxes = Array.catMaybes do
  slant ← slants
  box ← boxes
  pure (forbiddenAlong offAxis margin slant box)
  where
  margin = sixteenthOfEm (settingsOf placing.style)

-- | Whether the interval forbids the whole number of steps.
holds ∷ Units → Forbidden → Boolean
holds steps interval = interval.after < steps && steps < interval.before

yOfPoint ∷ Point → Units
yOfPoint (Point point) = point.y
