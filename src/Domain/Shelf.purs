-- | The shelf compared (P3-T02a ruling 4; the design's "Rays, the shelf,
-- | and where pending clauses stop", F-A, R2-3): each shelf interval of a
-- | side keeps, from every interval of the other side, the gap and the
-- | reach of the connector of the interval that starts after it, so that
-- | each pending clause ends before the column of the next anchor to its
-- | right, the column the drop keeps a clause out of
-- | (`Domain.ReserveDrop`), by the one rule `besideRay` (review 3, F3).
-- | Along x, as a least offset beside Kennedy's fit (`shelfFit`,
-- | `Domain.Reserve`); at a placement that moves a side another way, as
-- | a test of where the two sides stand (`shelvesApart`, review 4, F4).
-- | The rule is the design's, adapted from the oracle's evidence, with no
-- | published source of its own.
module Domain.Shelf
  ( besideRay
  , shelfFit
  , shelvesApart
  ) where

import Prelude

import Data.Array as Array
import Domain.Geometry (Units)
import Domain.Shear
  ( Sheared
  , ShelfInterval
  , negateSheared
  , unitsAtLeast
  )

-- | How far from a connector's line in u anything else keeps: the
-- | connector's reach and the margin.
besideRay ∷ ∀ r. Sheared → { reach ∷ Sheared | r } → Sheared
besideRay margin reserved = reserved.reach <> margin

-- | Each next interval, less its anchor's reach, the gap after each
-- | placed one: the next anchor's column clear of the placed clause.
shelfFit ∷ Sheared → Array ShelfInterval → Array ShelfInterval → Array Units
shelfFit margin placed next = do
  before ← placed
  after ← next
  pure
    ( unitsAtLeast
        (before.right <> besideRay margin after <> negateSheared after.left)
    )

-- | Whether every interval of one side and every one of the other, where
-- | they stand, lie apart by the rule, whichever comes first in u.
shelvesApart ∷ Sheared → Array ShelfInterval → Array ShelfInterval → Boolean
shelvesApart margin one other = Array.all apart do
  first ← one
  second ← other
  pure { first, second }
  where
  apart { first, second } = endsBefore first second || endsBefore second first
  endsBefore before after = before.right <> besideRay margin after <= after.left
