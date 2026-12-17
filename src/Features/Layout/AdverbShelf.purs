-- | The shelf at the first adverb of a whole phrase
-- | (`Features.Layout.AdverbOffset`; P3-T02a ruling 4; review 4, F4):
-- | its shelf intervals and those of the preposition's own adverbs lie
-- | apart by the gap and the reach of the later one's connector, the rule
-- | every other shelf fit keeps (`Domain.Shelf`).
-- |
-- | A step across the slant moves the adverb and its intervals left in u. So
-- | for each two intervals, one the adverb's and one
-- | another's, the steps at which they meet are one run: after the last
-- | at which the adverb's still starts the rule's clearance after the
-- | other ends, and before the first at which it ends that clearance
-- | before the other starts, from which on it does at every step
-- | (`shelfRuns`). The search passes over each run whole, as it passes
-- | over those the descenders forbid, and runs at least to the end of
-- | the last (`shelfBound`); it still checks the shelf at every step it
-- | tries (`shelfClear`). The rule is the design's, adapted from the
-- | oracle's evidence (F-A, R2-3), with no published source of its own.
module Features.Layout.AdverbShelf
  ( shelfClear
  , shelfRuns
  , shelfBound
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum)
import Data.Maybe (fromMaybe)
import Domain.Fragment (Fragment)
import Domain.Geometry (Units, fromBigInt, fromInt, offsetBetween)
import Domain.Shear
  ( Sheared
  , ShelfInterval
  , fromUnits
  , negateSheared
  , shearOffset
  , toShearedParts
  )
import Domain.Shelf (besideRay, shelvesApart)
import Features.Layout.AdverbPlacing (Placing, topAt)
import Features.Layout.Descenders (Forbidden)
import Features.Layout.Style (settingsOf, sixteenthOfEm)
import JS.BigInt (BigInt)

-- | Whether every shelf interval of the adverb, hung as the fragments
-- | given, and every one of the preposition's own adverbs lie apart by
-- | the rule.
shelfClear ∷ Placing → Array Fragment → Boolean
shelfClear placing fragments = shelvesApart (shelfGap placing)
  (Array.concatMap _.shelf fragments)
  placing.besideShelf

-- | For each interval of the adverb hung at m = 0, as the fragments
-- | given, and each of the preposition's adverbs, the steps strictly
-- | between the last at which the adverb's lies right of the other by
-- | the rule and the first at which it lies left of it.
shelfRuns ∷ Placing → Array Fragment → Array Forbidden
shelfRuns placing atJunction = do
  own ← Array.concatMap _.shelf atJunction
  other ← placing.besideShelf
  pure (runOf (shelfGap placing) (acrossPerStep placing) own other)

-- | The step from which the adverb's intervals lie left of every one of
-- | the preposition's adverbs by the rule, and so at every step after;
-- | none when either has no interval.
shelfBound ∷ Placing → Array Fragment → Units
shelfBound placing atJunction = fromMaybe (fromInt 0)
  (maximum (map _.before (shelfRuns placing atJunction)))

shelfGap ∷ Placing → Sheared
shelfGap placing = fromUnits (sixteenthOfEm (settingsOf placing.style))

-- | How far left in u, in sheared parts, one step moves the adverb.
acrossPerStep ∷ Placing → BigInt
acrossPerStep placing = negate (toShearedParts (shearOffset step).u)
  where
  step = offsetBetween placing.junction (topAt placing.junction (fromInt 1))

-- | The run of steps at which the adverb's interval, moving left by the
-- | sheared parts given at each, meets the other: after the greatest m with
-- | other.right + clearance ≤ own.left - m across, and before the least
-- | m ≥ 0 with own.right - m across + clearance ≤ other.left.
runOf ∷ Sheared → BigInt → ShelfInterval → ShelfInterval → Forbidden
runOf gap across own other =
  { after: fromBigInt (toShearedParts rightOf / across)
  , before: fromBigInt
      (max zero (negate (negate (toShearedParts leftOf) / across)))
  }
  where
  rightOf = own.left <> negateSheared (besideRay gap own)
    <> negateSheared other.right
  leftOf = own.right <> besideRay gap other <> negateSheared other.left
