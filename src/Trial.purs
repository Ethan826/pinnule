module Trial (module Extent, module Foldable, module Geometry, offsetOf) where

import Prelude
import Data.Foldable (any) as Foldable
import Domain.Extent (extentOf, merge, noExtent) as Extent
import Domain.Geometry (Offset(..), Units, times)
import Domain.Geometry (negateUnits) as Geometry
import Domain.Slope (modifierDimensions)

offsetOf ∷ Units → Offset
offsetOf steps = Offset
  { x: times modifierDimensions.run steps, y: times modifierDimensions.fall steps }
