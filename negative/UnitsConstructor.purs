-- | The units constructor is hidden: a length is built only by `fromInt`.
-- expect: Unknown data constructor Geometry.Units
module Negative.UnitsConstructor where

import Prelude

import Domain.Geometry as Geometry

forged ∷ Geometry.Units
forged = Geometry.Units zero
