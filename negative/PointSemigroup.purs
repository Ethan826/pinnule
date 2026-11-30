-- | Points have no `Semigroup`: two places do not add.
-- expect: Data.Semigroup.Semigroup Point
module Negative.PointSemigroup where

import Prelude

import Domain.Geometry as Geometry

sum ∷ Geometry.Point
sum = origin <> origin
  where
  origin = Geometry.Point { x: mempty, y: mempty }
