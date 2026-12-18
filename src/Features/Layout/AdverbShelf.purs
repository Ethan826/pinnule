-- | The shelf of the adverb of a whole phrase stays apart from the
-- | preposition's adverbs' shelves (G4a ruling 8 and P3-T02a ruling 4).
-- | Each depth step moves the adverb left in the connector shear, so the
-- | steps forbidden by two intervals form one open interval.
module Features.Layout.AdverbShelf (shelfRuns) where

import Prelude

import Domain.Geometry (Offset(..), fromBigInt, fromInt)
import Domain.Shear
  ( Sheared
  , ShelfInterval
  , fromUnits
  , negateSheared
  , shearOffset
  , toShearedParts
  )
import Domain.Shelf (besideRay)
import Features.Layout.AdverbPlacing (depthStep)
import Features.Layout.Descenders (Forbidden)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)
import JS.BigInt (BigInt)

shelfRuns ∷ Style → Array ShelfInterval → Array ShelfInterval → Array Forbidden
shelfRuns style fixed moving = do
  own ← moving
  other ← fixed
  pure (runOf gap across own other)
  where
  gap = fromUnits (sixteenthOfEm (settingsOf style))
  step = Offset { x: mempty, y: fromInt depthStep }
  across = negate (toShearedParts (shearOffset step).u)

-- | After the last step where the moving shelf lies right of the fixed
-- | one and before the first step where it lies left, both by the gap.
runOf ∷ Sheared → BigInt → ShelfInterval → ShelfInterval → Forbidden
runOf gap across own other =
  { after: fromBigInt (toShearedParts rightOf / across)
  , before: fromBigInt
      (max zero (negate (negate (toShearedParts leftOf) / across)))
  }
  where
  rightOf = own.left <> negateSheared (besideRay gap own)
    <> negateSheared other.right
  leftOf = own.right <> besideRay gap other <> negateSheared other.left
