-- | Where strokes meet, exactly, in corner parts of a unit (P3-T02a; review 3,
-- | F1 and F2):
-- |
-- | - whether the interiors of two convex polygons meet, by the
-- |   separating axis theorem (the hyperplane separation theorem for
-- |   convex sets, any computational-geometry text): they do not exactly
-- |   when the edge normal of one of them separates their projections,
-- |   touching allowed; faithful;
-- | - whether a shape is a stroke a ray starts on (`supports`): one of
-- |   the strokes the ray carries (`Domain.Shear`), corner for corner, as
-- |   drawn and moved with it. A connector starts on its anchor's line
-- |   and ends on its port's, and its rays start there, so these are the
-- |   contacts they are meant to make. The stroke is named where the ray
-- |   is made, never inferred from where a shape stands: a label or a
-- |   stroke standing there by chance is no support (review 4, F1). The
-- |   rule is the design's, with no published source of its own.
module Domain.Contact
  ( interiorsMeet
  , apartBy
  , rightShift
  , supports
  , besidesSupport
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum, minimum)
import Data.Maybe (Maybe(..), maybe)
import Domain.Extent (CornerPoint)
import Domain.Geometry (Units, fromBigInt, toBigInt)
import Domain.Shear (Stroke)
import Domain.Slope (cornerPartsPerUnit)
import JS.BigInt (BigInt)

type Span = { least ∷ BigInt, greatest ∷ BigInt }

-- | Whether the interiors of the two convex polygons meet. A polygon with
-- | no area has no interior, and meets nothing.
interiorsMeet ∷ Array CornerPoint → Array CornerPoint → Boolean
interiorsMeet first second = hasArea first && hasArea second
  && Array.all (overlapsAlong first second)
    (normalsOf first <> normalsOf second)

-- | The separating axis test with a margin. Squaring the projection gap
-- | and the axis length compares the normalized gap without rounding.
apartBy ∷ Units → Array CornerPoint → Array CornerPoint → Boolean
apartBy margin first second = Array.any separated
  (normalsOf first <> normalsOf second)
  where
  separated normal = maybe true (clear normal)
    (gapOf <$> spanAlong normal first <*> spanAlong normal second)
  gapOf a b = max (b.least - a.greatest) (a.least - b.greatest)
  clear normal gap = gap >= zero && gap * gap >= distance * distance * dot
    normal
    normal
  distance = toBigInt margin * cornerPartsPerUnit

-- | Least whole move to the right that clears a pair currently in
-- | contact. On each normal with positive x, translating the second
-- | polygon increases its projection gap linearly. The least of those
-- | separating distances is the open forbidden interval's right end.
-- | The same squared comparison as apartBy keeps the margin exact.
rightShift ∷ Units → Array CornerPoint → Array CornerPoint → Maybe Units
rightShift margin first second
  | apartBy margin first second = Just mempty
  | otherwise = separated unit
      where
      separated _ = fromBigInt <$> minimum (Array.mapMaybe distance axes)
      axes = normalsOf first <> normalsOf second
      distance axis = shiftAlong margin first second (rightward axis)

-- | Whether the shape is one of the strokes the ray carries as its
-- | support.
supports ∷ ∀ r. { support ∷ Array Stroke | r } → Array CornerPoint → Boolean
supports ray shape = Array.elem shape ray.support

-- | The shapes but the strokes given.
besidesSupport ∷ Array Stroke → Array (Array CornerPoint) → Array Stroke
besidesSupport support = Array.filter (not <<< (_ `Array.elem` support))

rightward ∷ CornerPoint → CornerPoint
rightward axis = if axis.x < zero then opposite else axis
  where
  opposite = { x: negate axis.x, y: negate axis.y }

shiftAlong
  ∷ Units → Array CornerPoint → Array CornerPoint → CornerPoint → Maybe BigInt
shiftAlong margin first second axis
  | axis.x == zero = Nothing
  | otherwise = separating
      where
      separating = ado
        fixed ← spanAlong axis first
        moving ← spanAlong axis second
        in shiftForGap margin axis (moving.least - fixed.greatest)

-- | The length of the normal lies between its largest component and
-- | the sum of its absolute components. These give a bracket of at
-- | most `margin` whole shifts, regardless of the polygons' size or
-- | separation. Binary search inside that bracket compares squares.
shiftForGap ∷ Units → CornerPoint → BigInt → BigInt
shiftForGap margin axis gap =
  if clear low then low else firstClear clear low high
  where
  { low, high } = shiftBounds margin axis gap
  motion = axis.x * cornerPartsPerUnit
  distance = toBigInt margin * cornerPartsPerUnit
  needed = distance * distance * dot axis axis
  clear shift = apart (gap + shift * motion)
  apart projection = projection >= zero && projection * projection >= needed

shiftBounds ∷ Units → CornerPoint → BigInt → { low ∷ BigInt, high ∷ BigInt }
shiftBounds margin axis gap =
  { low: bound (max run rise), high: bound (run + rise) }
  where
  run = axis.x
  rise = max axis.y (negate axis.y)
  distance = toBigInt margin * cornerPartsPerUnit
  motion = run * cornerPartsPerUnit
  bound length = max zero (negate (negate (distance * length - gap) / motion))

-- | The lower endpoint clashes, the upper clears.
firstClear ∷ (BigInt → Boolean) → BigInt → BigInt → BigInt
firstClear clear low high = if high - low <= one then high else bisect unit
  where
  middle = (low + high) / (one + one)
  bisect _ =
    if clear middle then firstClear clear low middle
    else firstClear clear middle high

-- | Whether the projections of the two polygons on the normal overlap by
-- | more than a point.
overlapsAlong ∷ Array CornerPoint → Array CornerPoint → CornerPoint → Boolean
overlapsAlong first second normal =
  maybe false identity
    ( spansOverlap <$> spanAlong normal first
        <*> spanAlong normal second
    )

spansOverlap ∷ Span → Span → Boolean
spansOverlap a b = a.least < b.greatest && b.least < a.greatest

spanAlong ∷ CornerPoint → Array CornerPoint → Maybe Span
spanAlong normal polygon = { least: _, greatest: _ } <$> minimum projections
  <*> maximum projections
  where
  projections = map (dot normal) polygon

dot ∷ CornerPoint → CornerPoint → BigInt
dot a b = a.x * b.x + a.y * b.y

-- | A normal of each edge of some length, the last edge joining the last
-- | corner to the first.
normalsOf ∷ Array CornerPoint → Array CornerPoint
normalsOf polygon = Array.filter (_ /= origin)
  (Array.zipWith normalOf polygon (rotated polygon))
  where
  normalOf from to = { x: from.y - to.y, y: to.x - from.x }
  origin = { x: zero, y: zero }

-- | Whether the polygon encloses some area: twice its signed area is not
-- | zero.
hasArea ∷ Array CornerPoint → Boolean
hasArea polygon = Array.foldl add zero crossings /= zero
  where
  crossings = Array.zipWith cross polygon (rotated polygon)
  cross a b = a.x * b.y - a.y * b.x

-- | The corners from the second on, the first last.
rotated ∷ ∀ a. Array a → Array a
rotated items = Array.drop 1 items <> Array.take 1 items
