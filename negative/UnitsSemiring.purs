-- | Units have no `Semiring`: a length times a length is not a length.
-- expect: Data.Semiring.Semiring Units
module Negative.UnitsSemiring where

import Prelude

import Domain.Geometry as Geometry

area ∷ Geometry.Units
area = Geometry.fromInt 2 * Geometry.fromInt 3
