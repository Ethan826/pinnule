-- | The part of a shape past a ray's start, in sheared coordinates
-- | (`Domain.Shear`): what `Domain.Reserve` compares with the ray's
-- | column. A downward ray sees what lies strictly below its start, an
-- | upward one what lies strictly above; the stroke the ray starts on, its
-- | support, is never past it (`Domain.Contact.supports`; P3-T02a review
-- | 4, F1). Moved here from `Domain.Reserve` unchanged.
module Domain.RayPast (pastStart) where

import Prelude

import Data.Foldable (maximum, minimum)
import Data.Maybe (maybe)
import Domain.Clip (Fraction, Vertex, xsWithin)
import Domain.Contact (supports)
import Domain.Extent (CornerPoint)
import Domain.Shear (Heading(..), Ray, shearedCorner, toShearedParts)
import JS.BigInt (BigInt)

-- | The u of every point of the shape past the ray's start, if any lies
-- | strictly past it; none of the stroke the ray starts on.
pastStart ∷ Ray → Array CornerPoint → Array (Array Fraction)
pastStart ray shape
  | supports ray shape = []
  | otherwise = pastStartOf ray (map shearedCorner shape)

-- | The u of the sheared corners past the ray's start, by its heading.
pastStartOf ∷ Ray → Array Vertex → Array (Array Fraction)
pastStartOf ray sheared = case ray.heading of
  Downward → belowStart start sheared
  Upward → aboveStart start sheared
  where
  start = toShearedParts ray.start.y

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
