-- | The direction constructor is hidden, so the zero vector cannot be a
-- | direction.
-- expect: Unknown data constructor Primitive.Direction
module Negative.DirectionConstructor where

import Domain.Primitive as Primitive

forged ∷ Primitive.Direction
forged = Primitive.Direction { dx: 0, dy: 0 }
