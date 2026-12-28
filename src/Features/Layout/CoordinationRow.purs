-- | A coordination's conjuncts placed side by side from the last to the
-- | first (`Features.Layout.Coordination`): each stands as far right as
-- | lets the gap after it be the width its label needs and its extent end
-- | an em / 16 before theirs in every band both occupy, Kennedy's fit
-- | ("Drawing Trees", 1996), taken from the right.
module Features.Layout.CoordinationRow
  ( Placed
  , startedWith
  , placedBefore
  , gapUsed
  , gapAtLeast
  , belowAll
  , bandBelow
  , bottomOf
  , rebased
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (foldMap)
import Data.Maybe (Maybe(..), maybe)
import Domain.Extent (Extent, CornerPoint, fit, fitMoved, merge)
import Domain.Reserve (fitClear)
import Domain.Shear (Ray, ShelfInterval)
import Domain.Fragment (Fragment, shift)
import Domain.Geometry (Point(..), Units, fromInt, maxCorner, negateUnits)
import Features.Layout.CoordinationDraw (Placement)
import Features.Layout.Lowering (Contained)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)

-- | The conjuncts placed so far, from the leftmost, their extents merged,
-- | and the lowest point of them all.
type Placed =
  { rows ∷ NonEmptyArray Placement, extent ∷ Extent, bottom ∷ Units }

-- | The last conjunct, placed where it hangs.
startedWith ∷ Fragment → Placed
startedWith fragment =
  { rows: NonEmptyArray.singleton { offset: fromInt 0, fragment }
  , extent: fragment.extent
  , bottom: bottomOf fragment
  }

-- | The fragment placed left of those placed, as far right as lets the
-- | gap after it be the width given and its extent end an em / 16 before
-- | theirs in every band both occupy (Kennedy's fit, from the right).
placedBefore ∷ Style → Placed → Units → Fragment → Placed
placedBefore style placed width fragment =
  { rows: NonEmptyArray.cons { offset, fragment: moved } placed.rows
  , extent: merge placed.extent moved.extent
  , bottom: max placed.bottom (bottomOf moved)
  }
  where
  offset = offsetBefore style placed width fragment
  moved = shift offset fragment

-- | The width of the gap after the fragment placed before those placed:
-- | its least width, or wider where Kennedy's fit moves it further left.
gapUsed ∷ Style → Placed → Units → Fragment → Units
gapUsed style placed width fragment =
  (NonEmptyArray.head placed.rows).offset
    <> negateUnits (offsetBefore style placed width fragment)

-- | No more than the width of the gap after a fragment that draws the
-- | part given, placed before those placed (owner ruling R2 of the
-- | continuation): Kennedy's fit takes the most any band needs, and a
-- | fragment holding the part needs in each of its bands at least what
-- | the part needs there.
gapAtLeast ∷ Style → Placed → Units → Contained → Units
gapAtLeast style placed width part =
  (NonEmptyArray.head placed.rows).offset
    <> negateUnits (offsetWith placed width fitted)
  where
  hair = sixteenthOfEm (settingsOf style)
  moved = fitMoved hair part.bands part.along part.extent placed.extent
  fitted = maybe moved (Just <<< larger moved)
    (fit hair part.fixed placed.extent)
  larger found other = maybe other (max other) found

-- | A band below the lowest point of those placed: an object whose top
-- | lies below it occupies none of their bands.
belowAll ∷ Style → Placed → Units
belowAll style placed = bandBelow style placed.bottom

-- | A band below the lowest point given.
bandBelow ∷ Style → Units → Units
bandBelow style bottom = bottom <> (settingsOf style).bandHeight

-- | The lowest point the fragment draws.
bottomOf ∷ Fragment → Units
bottomOf fragment = yOf (maxCorner fragment.bounds)

-- | The rows moved so that the first stands at no offset.
rebased ∷ NonEmptyArray Placement → NonEmptyArray Placement
rebased rows = map moved rows
  where
  first = (NonEmptyArray.head rows).offset
  back = negateUnits first
  moved row = { offset: row.offset <> back, fragment: shift back row.fragment }

-- | Where the fragment stands placed before those placed: its gap's least
-- | width before the first of them, or further left if their extents,
-- | or the rays and shelf of either side, need it (`Domain.Reserve`,
-- | P3-T02a ruling 3).
offsetBefore ∷ Style → Placed → Units → Fragment → Units
offsetBefore style placed width fragment = offsetWith placed width fitted
  where
  fitted = fitClear (sixteenthOfEm (settingsOf style)) fragment
    (reservedOf placed)

-- | The conjuncts placed so far as one side of a fit: their merged
-- | extent, and every shape, ray and shelf interval of theirs.
reservedOf
  ∷ Placed
  → { extent ∷ Extent
    , shapes ∷ Array (Array CornerPoint)
    , rays ∷ Array Ray
    , shelf ∷ Array ShelfInterval
    }
reservedOf placed =
  { extent: placed.extent
  , shapes: foldMap _.fragment.shapes placed.rows
  , rays: foldMap _.fragment.rays placed.rows
  , shelf: foldMap _.fragment.shelf placed.rows
  }

-- | Where a fragment stands placed before those placed, given Kennedy's
-- | fit of its extent against theirs, if they share a band.
offsetWith ∷ Placed → Units → Maybe Units → Units
offsetWith placed width fitted =
  maybe spaced (min spaced <<< negateUnits) fitted
  where
  spaced = spacedBefore placed width

-- | The gap's least width before the first conjunct placed.
spacedBefore ∷ Placed → Units → Units
spacedBefore placed width =
  (NonEmptyArray.head placed.rows).offset <> negateUnits width

yOf ∷ Point → Units
yOf (Point point) = point.y
