-- | The stroke constructor is hidden, so a stroke of width zero cannot be
-- | built.
-- expect: Unknown data constructor Primitive.Stroke
module Negative.StrokeConstructor where

import Domain.Geometry as Geometry
import Domain.Primitive as Primitive

forged ∷ Primitive.Stroke
forged = Primitive.Stroke
  { width: Geometry.fromInt 0, pattern: Primitive.Solid }
