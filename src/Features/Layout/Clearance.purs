-- | Whether one convex shape lies a margin beyond another, decided
-- | exactly by the separating axis theorem (de Berg et al., Computational
-- | Geometry, 3rd ed., 2008; Gottschalk, Lin and Manocha, "OBBTree",
-- | SIGGRAPH 1996): two convex polygons are at least d apart along an
-- | axis when their projections onto it are d apart, and they are apart
-- | when that holds along the normal of some edge of either. Every shape
-- | passed here has edges along the level, upright, slant or slant normal,
-- | so these four axes supply the separating directions. The margin is met
-- | when it holds along one of them, the
-- | measure `Features.Layout.Leg` already uses along the slant.
-- |
-- | It is asked in one order: that the second shape lies the margin
-- | beyond the first rightward, downward or down the slant, or the margin
-- | apart either way across the slant. Moving the second shape down the
-- | slant by one step only adds to each of the first three gaps and leaves
-- | the fourth as it was, so once it holds it holds for every move further
-- | down: a monotone predicate, whose first true step a binary search
-- | finds (Knuth, The Art of Computer Programming, vol. 3, section 6.2.1).
-- | Points are in corner parts of a unit and all arithmetic is on `BigInt`.
module Features.Layout.Clearance (clearBeyond) where

import Prelude

import Domain.Slope (cornerPartsPerUnit, Axis, modifierSlant, slopeAxes)

import Data.Array as Array
import Data.Foldable (maximum, minimum)
import Data.Maybe (Maybe(..))
import Domain.Extent (CornerPoint)
import Domain.Geometry (Units, toBigInt)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | The least and greatest projection of a polygon onto an axis.
type Span = { least ∷ BigInt, greatest ∷ BigInt }

-- | Rightward, downward and down the slant: the axes along which a step
-- | down the slant adds to the gap.
downward ∷ Array Axis
downward =
  [ { x: one, y: zero, length: one }
  , { x: zero, y: one, length: one }
  , (slopeAxes modifierSlant).along
  ]

-- | Across the slant, where a step down the slant leaves gaps unchanged.
across ∷ Axis
across =
  (slopeAxes modifierSlant).across

-- | Whether the second polygon lies at least `margin` beyond the first
-- | along x, y or the slant, or at least `margin` apart across it. A
-- | polygon with no vertices occupies nothing, so it is clear of
-- | everything.
clearBeyond ∷ Units → Array CornerPoint → Array CornerPoint → Boolean
clearBeyond margin a b =
  Array.any (apartAlong beyond margin a b) downward
    || apartAlong eitherWay margin a b across

-- | Whether the projections onto the axis are the margin apart, the gap
-- | measured as the function given.
apartAlong
  ∷ (Span → Span → BigInt)
  → Units
  → Array CornerPoint
  → Array CornerPoint
  → Axis
  → Boolean
apartAlong gapOf margin a b axis = case spanOf axis a, spanOf axis b of
  Just first, Just second → atLeast margin axis (gapOf first second)
  _, _ → true

-- | Whether a gap between projections onto the axis, in corner parts and scaled
-- | by the axis's length, is at least the margin.
atLeast ∷ Units → Axis → BigInt → Boolean
atLeast margin axis gap = gap >= toBigInt margin * cornerPartsPerUnit *
  BigInt.fromInt axis.length

-- | The larger of the two gaps between two spans, negative when they
-- | overlap.
eitherWay ∷ Span → Span → BigInt
eitherWay first second = max (beyond first second) (beyond second first)

-- | How far the second span starts after the first ends.
beyond ∷ Span → Span → BigInt
beyond first second = second.least - first.greatest

-- | The least and greatest projection of the polygon onto the axis.
spanOf ∷ Axis → Array CornerPoint → Maybe Span
spanOf axis polygon = spanWith <$> minimum projections <*> maximum projections
  where
  projections = map project polygon
  project vertex = BigInt.fromInt axis.x * vertex.x + BigInt.fromInt axis.y *
    vertex.y
  spanWith least greatest = { least, greatest }
