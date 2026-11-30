-- | Boxes have no `Monoid`: there is no empty box.
-- expect: Data.Monoid.Monoid Box
module Negative.BoxMonoid where

import Prelude

import Domain.Geometry as Geometry

empty ∷ Geometry.Box
empty = mempty
