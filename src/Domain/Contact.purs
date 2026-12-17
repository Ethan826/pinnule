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
  , supports
  , besidesSupport
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum, minimum)
import Data.Maybe (Maybe, maybe)
import Domain.Extent (CornerPoint)
import Domain.Shear (Stroke)
import JS.BigInt (BigInt)

type Span = { least ∷ BigInt, greatest ∷ BigInt }

-- | Whether the interiors of the two convex polygons meet. A polygon with
-- | no area has no interior, and meets nothing.
interiorsMeet ∷ Array CornerPoint → Array CornerPoint → Boolean
interiorsMeet first second = hasArea first && hasArea second
  && Array.all (overlapsAlong first second)
    (normalsOf first <> normalsOf second)

-- | Whether the shape is one of the strokes the ray carries as its
-- | support.
supports ∷ ∀ r. { support ∷ Array Stroke | r } → Array CornerPoint → Boolean
supports ray shape = Array.elem shape ray.support

-- | The shapes but the strokes given.
besidesSupport ∷ Array Stroke → Array (Array CornerPoint) → Array Stroke
besidesSupport support = Array.filter (not <<< (_ `Array.elem` support))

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
