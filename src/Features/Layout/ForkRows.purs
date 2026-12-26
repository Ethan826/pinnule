-- | The closing span's boundary rows (G2e1 ruling 3). The first
-- | conjunct may reach above the stack, and the last below it.
module Features.Layout.ForkRows (Wall, wallRows, printedWallRows) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum, minimum)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Sides(..), closes, opens)
import Domain.Extent (bandsOf)
import Domain.Fragment (lower)
import Domain.Geometry (Units, negateUnits, toBigInt)
import Domain.Optimization.LineWidths (Clearance, Location(..))
import Features.Layout.LineStretch (StretchContent)
import JS.BigInt (BigInt)

type Wall =
  { sides ∷ Sides
  , first ∷ Boolean
  , last ∷ Boolean
  , hair ∷ Units
  , halfJoiner ∷ Units
  , bandHeight ∷ Units
  , height ∷ Units
  }

-- | Rows against the end and, for a fork opening and closing, the
-- | start. The bounds come from occupied bands in the line's own axes.
wallRows ∷ Wall → Array StretchContent → Array Clearance
wallRows = rowsWith mempty

-- | At an opening corner the dashed stroke is centered on the line's
-- | start, so content clears half of that stroke and a hair.
printedWallRows ∷ Wall → Array StretchContent → Array Clearance
printedWallRows wall = rowsWith (wall.hair <> wall.halfJoiner) wall

rowsWith ∷ Units → Wall → Array StretchContent → Array Clearance
rowsWith openingMargin wall contents = Array.concat
  (Array.mapWithIndex rowsAt contents)
  where
  rowsAt index = rowsFor openingMargin wall (Array.length contents) index

rowsFor ∷ Units → Wall → Int → Int → StretchContent → Array Clearance
rowsFor openingMargin wall count index content =
  Array.catMaybes [ endRow <$> rightmost, startRow <$> left ]
  where
  intervals = walledIntervals wall content
  rightmost = if closes wall.sides then maxRight else Nothing
  maxRight = maximum (map _.right intervals)
  left = if opens wall.sides then leftmost else Nothing
  leftmost = minimum (map _.left intervals)
  margin =
    if wall.sides == Closing then wall.hair <> wall.halfJoiner else wall.hair
  endRow right =
    { first: Content index
    , last: Boundary count
    , bound: toBigInt (right <> margin)
    }
  startRow low =
    { first: Boundary 0
    , last: Content index
    , bound: toBigInt (openingMargin <> negateUnits low)
    }

walledIntervals
  ∷ Wall → StretchContent → Array { left ∷ Units, right ∷ Units }
walledIntervals wall content = map _.interval
  (Array.filter (inside wall) (bandsOf relative.extent))
  where
  relative = lower wall.bandHeight (negateUnits wall.height)
    content.part.fragment

-- | The baseline is in band -1 (Domain.Extent). The bands above and
-- | below it are walled only on the side facing another conjunct.
inside
  ∷ Wall
  → { band ∷ BigInt, interval ∷ { left ∷ Units, right ∷ Units } }
  → Boolean
inside wall band = band.band == negate one
  || (band.band >= zero && not wall.last)
  || (band.band < negate one && not wall.first)
