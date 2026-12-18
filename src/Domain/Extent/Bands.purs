-- | Clip a convex polygon to horizontal bands, rounding intervals out.
module Domain.Extent.Bands
  ( Interval
  , CornerPoint
  , clipBands
  , rectangleBands
  ) where

import Prelude

import Data.Foldable (maximum, minimum)
import Data.Map (Map)
import Data.Map as Map
import Data.Maybe (Maybe, fromMaybe, maybe)
import Domain.Clip (roundedDown, roundedUp, xsWithin)
import Domain.Geometry (Units, fromBigInt, toBigInt)
import JS.BigInt (BigInt)

-- | The least and greatest x something occupies in one band.
type Interval = { left ∷ Units, right ∷ Units }

-- | A point in the corner scale, which holds exact stroke and text corners.
type CornerPoint = { x ∷ BigInt, y ∷ BigInt }

-- | The polygon clipped to the bands it occupies.
clipBands ∷ BigInt → Units → Array CornerPoint → Map BigInt Interval
clipBands scale height polygon = fromMaybe Map.empty clipped
  where
  tall = scale * toBigInt height
  heights = map _.y polygon
  bandAt = bandHolding tall
  clipped = clipOccupied scale tall polygon <$> (bandAt <$> minimum heights)
    <*> (bandAt <$> maximum heights)

-- | Every band intersecting an axis-aligned rectangle has the same
-- | interval, so round the two x-coordinates once.
rectangleBands
  ∷ BigInt → Units → CornerPoint → CornerPoint → Map BigInt Interval
rectangleBands scale height first second =
  if tall <= zero then Map.empty else gather highest Map.empty
  where
  tall = scale * toBigInt height
  lowest = bandHolding tall (min first.y second.y)
  highest = bandHolding tall (max first.y second.y)
  interval =
    { left: fromBigInt (min first.x second.x / scale)
    , right: fromBigInt (negate (negate (max first.x second.x) / scale))
    }
  gather band found
    | band < lowest = found
    | otherwise = gather previous placed
        where
        previous = band - one
        placed = Map.insert band interval found

-- | The band holding y, for bands `tall` corner parts high: the least j with
-- | y ≤ (j + 1) × tall, which is ceil(y / tall) - 1.
bandHolding ∷ BigInt → BigInt → BigInt
bandHolding tall y = negate (negate y / tall) - one

-- | The clipped interval of every band from `lowest` to `highest`, from
-- | the highest index down, so that each is added once.
clipOccupied
  ∷ BigInt → BigInt → Array CornerPoint → BigInt → BigInt → Map BigInt Interval
clipOccupied scale tall polygon lowest highest = gather
  { band: highest, found: Map.empty }
  where
  gather { band, found }
    | tall <= zero || band < lowest = found
    | otherwise = gather (stepDown band found)
  stepDown band found = { band: band - one, found: withBand band found }
  withBand band found = maybe found (inserted band found)
    (clip scale tall polygon band)
  inserted band found interval = Map.insert band interval found

-- | The x-range of the polygon within the closed band, rounded outward:
-- | over the vertices inside it and the points where its edges cross the
-- | band's top and bottom. The polygon is convex, so these hold its least
-- | and greatest x there.
clip ∷ BigInt → BigInt → Array CornerPoint → BigInt → Maybe Interval
clip scale tall polygon band = intervalOf
  <$> minimum (map (roundedDown scale) crossings)
  <*> maximum (map (roundedUp scale) crossings)
  where
  top = band * tall
  crossings = xsWithin top (top + tall) polygon
  intervalOf left right = { left: fromBigInt left, right: fromBigInt right }
