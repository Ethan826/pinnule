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
-- |
-- | Each check has a fast path, taken only when no side has a ray (the
-- | P3-T02a follow-up): the fit is then Kennedy's and the shelf's alone,
-- | and no ray is met; the general paths (`fitClearGeneral`,
-- | `raysMetGeneral`) give exactly the same there, which the tests pin.
module Domain.Reserve
  ( Reserving
  , USpan
  , fitClear
  , fitClearGeneral
  , sideOf
  , spanPast
  , raysMet
  , raysMetGeneral
  , withinReach
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum, minimum)
import Data.Maybe (Maybe, maybe)
import Data.Tuple (Tuple(..))
import Domain.Clip (Fraction, roundedDown, roundedUp)
import Domain.Extent (Extent, CornerPoint, fit)
import Domain.Geometry (Units)
import Domain.RayPast (pastStart)
import Domain.Shear
  ( Heading(..)
  , Ray
  , Sheared
  , ShelfInterval
  , fromShearedParts
  , fromUnits
  , negateSheared
  , toShearedParts
  , unitsAtLeast
  )
import Domain.Shelf (besideRay, shelfFit)
import JS.BigInt (BigInt)

-- | What a side of a placement reserves beside what it draws.
type Reserving r =
  ( shapes ∷ Array (Array CornerPoint)
  , rays ∷ Array Ray
  , shelf ∷ Array ShelfInterval
  | r
  )

-- | The least and greatest u of a shape, or of a part of one, in whole
-- | sheared parts.
type USpan = { least ∷ BigInt, greatest ∷ BigInt }

-- | The least offset along x at which `next` clears `placed`: Kennedy's
-- | fit of their extents, the rays and the shelf; `Nothing` when nothing
-- | constrains it. With no ray on either side, the rays are not visited.
fitClear
  ∷ ∀ a b
  . Units
  → Record (Reserving (extent ∷ Extent | a))
  → Record (Reserving (extent ∷ Extent | b))
  → Maybe Units
fitClear gap placed next
  | Array.null placed.rays && Array.null next.rays = unrayedFit gap placed next
  | otherwise = fitClearGeneral gap placed next

-- | `fitClear` by its general path, whatever the sides hold.
fitClearGeneral
  ∷ ∀ a b
  . Units
  → Record (Reserving (extent ∷ Extent | a))
  → Record (Reserving (extent ∷ Extent | b))
  → Maybe Units
fitClearGeneral gap placed next = maximum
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
-- | (`Features.Layout.Connector`). With no ray on any piece, none is met,
-- | and the pieces are not visited.
raysMet ∷ ∀ r. Units → Array (Record (Reserving r)) → Boolean
raysMet gap pieces
  | Array.all (Array.null <<< _.rays) pieces = false
  | otherwise = raysMetGeneral gap pieces

-- | `raysMet` by its general path, whatever the pieces hold.
raysMetGeneral ∷ ∀ r. Units → Array (Record (Reserving r)) → Boolean
raysMetGeneral gap pieces = Array.any rayMet (Array.mapWithIndex Tuple pieces)
  where
  margin = fromUnits gap
  rayMet (Tuple index piece) = Array.any (metByOthers (othersThan index pieces))
    piece.rays
  metByOthers others ray =
    Array.any (meets ray) (Array.concatMap _.shapes others)
      || Array.any (raysCross margin ray) (Array.concatMap _.rays others)
  meets ray shape = maybe false (withinReach margin ray) (spanPast ray shape)

-- | The least and greatest u, in whole sheared parts rounded outward, of the
-- | part of the shape strictly past the ray's start, if any lies there.
spanPast ∷ Ray → Array CornerPoint → Maybe USpan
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
  middle = toShearedParts ray.start.u
  width = toShearedParts (besideRay margin ray)

-- | Kennedy's fit and the shelf's, the rays left unvisited.
unrayedFit
  ∷ ∀ a b
  . Units
  → Record (Reserving (extent ∷ Extent | a))
  → Record (Reserving (extent ∷ Extent | b))
  → Maybe Units
unrayedFit gap placed next = maximum
  ( Array.fromFoldable (fit gap placed.extent next.extent)
      <> shelfFit (fromUnits gap) placed.shelf next.shelf
  )

-- | Whether two rays, where they stand, lie within both reaches and the
-- | margin of each other in u, open, as `withinReach` is, and share some
-- | height: two running one way always do; a downward one and an upward
-- | one do when the upward one starts strictly below the other's start.
raysCross ∷ Sheared → Ray → Ray → Boolean
raysCross margin first second = near && overlapping first.heading second.heading
  where
  apart = toShearedParts first.start.u - toShearedParts second.start.u
  reaches = toShearedParts (first.reach <> second.reach <> margin)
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
  edge = toShearedParts (ray.start.u <> besideRay margin ray)
  neededBy least = unitsAtLeast (fromShearedParts (edge - least))

-- | The least d with the ray, moved d, the reach and the margin past the
-- | greatest u of a shape past its start.
leftOfRay ∷ Sheared → Ray → Array Fraction → Maybe Units
leftOfRay margin ray us = neededBy <$> maximum (map (roundedUp one) us)
  where
  edge = toShearedParts (besideRay margin ray <> negateSheared ray.start.u)
  neededBy greatest = unitsAtLeast (fromShearedParts (greatest + edge))

-- | The least d putting the second ray both reaches and the margin right
-- | of the first.
raysApart ∷ Sheared → Ray → Ray → Units
raysApart margin first second = unitsAtLeast
  ( first.start.u <> first.reach <> second.reach <> margin
      <> negateSheared second.start.u
  )
