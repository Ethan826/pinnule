-- | Rays and the shelf compared beside Kennedy's fit ("Drawing Trees",
-- | 1996), never folded into its bands (P3-T02a rulings 3 and 4; the
-- | design's "Rays, the shelf, and where pending clauses stop", R2-4 and
-- | R2-5). It is decided in sheared coordinates (`Domain.Shear`), where
-- | every ray is upright, on the exact polygons of the shapes: a ray has
-- | no end, so no band could hold it. Along x (`fitClear`):
-- |
-- | - the next side's shapes, past the start of a ray of the placed
-- |   side, stand the ray's reach and the gap to its right;
-- | - the placed side's shapes, past the start of a ray of the next
-- |   side, stand as far to its left;
-- | - rays of the two sides keep both reaches and the gap between them;
-- | - every shelf interval of the next side starts, less its anchor's
-- |   reach, the gap after every one of the placed side ends (F-A;
-- |   `Domain.Shelf`).
-- |
-- | A shape meets a ray's column only if it comes strictly nearer than
-- | the reach and the gap (`withinReach`), here and in the drop alike
-- | (review 3, F5). A stroke the ray carries as its support is no
-- | crossing (`Domain.Contact.supports`; review 4, F1). All of it is a
-- | least offset, as Kennedy's is, and the fit takes the most any of it
-- | needs; the drop is `Domain.ReserveDrop`.
module Domain.Reserve
  ( Reserving
  , USpan
  , fitClear
  , sideOf
  , spanPast
  , raysMet
  , withinReach
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum, minimum)
import Data.Maybe (Maybe, maybe)
import Data.Tuple (Tuple(..))
import Domain.Clip (Fraction, Vertex, roundedDown, roundedUp, xsWithin)
import Domain.Contact (supports)
import Domain.Extent (Extent, TenthPoint, fit)
import Domain.Geometry (Units)
import Domain.Shear
  ( Heading(..)
  , Ray
  , Sheared
  , ShelfInterval
  , fromFortieths
  , fromUnits
  , negateSheared
  , shearedCorner
  , toFortieths
  , unitsAtLeast
  )
import Domain.Shelf (besideRay, shelfFit)
import JS.BigInt (BigInt)

-- | What a side of a placement reserves beside what it draws.
type Reserving r =
  ( shapes ∷ Array (Array TenthPoint)
  , rays ∷ Array Ray
  , shelf ∷ Array ShelfInterval
  | r
  )

-- | The least and greatest u of a shape, or of a part of one, in whole
-- | fortieths.
type USpan = { least ∷ BigInt, greatest ∷ BigInt }

-- | The least offset along x at which `next` clears `placed`: Kennedy's
-- | fit of their extents, the rays and the shelf; `Nothing` when nothing
-- | constrains it.
fitClear
  ∷ ∀ a b
  . Units
  → Record (Reserving (extent ∷ Extent | a))
  → Record (Reserving (extent ∷ Extent | b))
  → Maybe Units
fitClear gap placed next = maximum
  ( Array.fromFoldable (fit gap placed.extent next.extent)
      <> raysFit (fromUnits gap) placed next
      <> shelfFit (fromUnits gap) placed.shelf next.shelf
  )

-- | One side of a fit whose extent is not the merge of its pieces' own,
-- | a part of it or more: that extent, with every shape, ray and shelf
-- | interval of the pieces it stands for.
sideOf
  ∷ ∀ r
  . Extent
  → Array (Record (Reserving r))
  → Record (Reserving (extent ∷ Extent))
sideOf extent pieces =
  { extent
  , shapes: Array.concatMap _.shapes pieces
  , rays: Array.concatMap _.rays pieces
  , shelf: Array.concatMap _.shelf pieces
  }

-- | Whether a ray of one piece meets another piece where the pieces
-- | stand: a shape of the other, past the ray's start, within the ray's
-- | reach and the gap of it, or a ray of the other within both reaches
-- | and the gap whose half-line shares some height with it (`raysCross`,
-- | review 4, F2). The two rays one connector consumes are never both
-- | here: the connector's placing takes them out first
-- | (`Features.Layout.Connector`).
raysMet ∷ ∀ r. Units → Array (Record (Reserving r)) → Boolean
raysMet gap pieces = Array.any rayMet (Array.mapWithIndex Tuple pieces)
  where
  margin = fromUnits gap
  rayMet (Tuple index piece) = Array.any (metByOthers (othersThan index pieces))
    piece.rays
  metByOthers others ray =
    Array.any (meets ray) (Array.concatMap _.shapes others)
      || Array.any (raysCross margin ray) (Array.concatMap _.rays others)
  meets ray shape = maybe false (withinReach margin ray) (spanPast ray shape)

-- | The least and greatest u, in whole fortieths rounded outward, of the
-- | part of the shape strictly past the ray's start, if any lies there.
spanPast ∷ Ray → Array TenthPoint → Maybe USpan
spanPast ray shape = spanOf
  <$> minimum (map (roundedDown one) us)
  <*> maximum (map (roundedUp one) us)
  where
  us = Array.concat (pastStart ray shape)
  spanOf least greatest = { least, greatest }

-- | Whether the span comes strictly nearer the ray than its reach and the
-- | margin: a span ending exactly there clears it.
withinReach ∷ Sheared → Ray → USpan → Boolean
withinReach margin ray span = span.least < middle + width
  && span.greatest > middle - width
  where
  middle = toFortieths ray.start.u
  width = toFortieths (besideRay margin ray)

-- | Whether two rays, where they stand, lie within both reaches and the
-- | margin of each other in u, open, as `withinReach` is, and share some
-- | height: two running one way always do; a downward one and an upward
-- | one do when the upward one starts strictly below the other's start.
raysCross ∷ Sheared → Ray → Ray → Boolean
raysCross margin first second = near && overlapping first.heading second.heading
  where
  apart = toFortieths first.start.u - toFortieths second.start.u
  reaches = toFortieths (first.reach <> second.reach <> margin)
  near = apart < reaches && negate apart < reaches
  overlapping Downward Upward = second.start.y > first.start.y
  overlapping Upward Downward = first.start.y > second.start.y
  overlapping _ _ = true

othersThan ∷ ∀ a. Int → Array a → Array a
othersThan index items = Array.take index items
  <> Array.drop (index + 1) items

-- | The offsets the rays of either side need.
raysFit
  ∷ ∀ a b
  . Sheared
  → Record (Reserving a)
  → Record (Reserving b)
  → Array Units
raysFit margin placed next =
  do
    ray ← placed.rays
    shape ← next.shapes
    Array.mapMaybe (rightOfRay margin ray) (pastStart ray shape)
    <> do
      ray ← next.rays
      shape ← placed.shapes
      Array.mapMaybe (leftOfRay margin ray) (pastStart ray shape)
    <> do
      first ← placed.rays
      second ← next.rays
      pure (raysApart margin first second)

-- | The least d with u + d at or past the ray's reach and the margin,
-- | for u the least of a shape past the ray's start.
rightOfRay ∷ Sheared → Ray → Array Fraction → Maybe Units
rightOfRay margin ray us = neededBy <$> minimum (map (roundedDown one) us)
  where
  edge = toFortieths (ray.start.u <> besideRay margin ray)
  neededBy least = unitsAtLeast (fromFortieths (edge - least))

-- | The least d with the ray, moved d, the reach and the margin past the
-- | greatest u of a shape past its start.
leftOfRay ∷ Sheared → Ray → Array Fraction → Maybe Units
leftOfRay margin ray us = neededBy <$> maximum (map (roundedUp one) us)
  where
  edge = toFortieths (besideRay margin ray <> negateSheared ray.start.u)
  neededBy greatest = unitsAtLeast (fromFortieths (greatest + edge))

-- | The least d putting the second ray both reaches and the margin right
-- | of the first.
raysApart ∷ Sheared → Ray → Ray → Units
raysApart margin first second = unitsAtLeast
  ( first.start.u <> first.reach <> second.reach <> margin
      <> negateSheared second.start.u
  )

-- | The u of every point of the shape past the ray's start, if any lies
-- | strictly past it; none of the stroke the ray starts on.
pastStart ∷ Ray → Array TenthPoint → Array (Array Fraction)
pastStart ray shape
  | supports ray shape = []
  | otherwise = pastStartOf ray (map shearedCorner shape)

-- | The u of the sheared corners past the ray's start, by its heading.
pastStartOf ∷ Ray → Array Vertex → Array (Array Fraction)
pastStartOf ray sheared = case ray.heading of
  Downward → belowStart start sheared
  Upward → aboveStart start sheared
  where
  start = toFortieths ray.start.y

belowStart ∷ BigInt → Array Vertex → Array (Array Fraction)
belowStart start sheared =
  maybe [] (partBelow start sheared) (maximum (map _.y sheared))

aboveStart ∷ BigInt → Array Vertex → Array (Array Fraction)
aboveStart start sheared =
  maybe [] (partAbove start sheared) (minimum (map _.y sheared))

-- | The u of the shape from a height down to its deepest point, if that
-- | lies below the height.
partBelow ∷ BigInt → Array Vertex → BigInt → Array (Array Fraction)
partBelow height sheared deepest
  | deepest > height = [ xsWithin height deepest sheared ]
  | otherwise = []

-- | The u of the shape from its highest point down to a height, if that
-- | lies above the height.
partAbove ∷ BigInt → Array Vertex → BigInt → Array (Array Fraction)
partAbove height sheared highest
  | highest < height = [ xsWithin highest height sheared ]
  | otherwise = []
