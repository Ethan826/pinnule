-- | How far right of a phrase's junction its object's words start at
-- | least (`Features.Layout.Junction`, `Features.Layout.PhraseParts`).
module Features.Layout.ObjectInset (objectInset) where

import Prelude

import Domain.Slope (modifierDimensions)

import Domain.Diagram (Role)
import Domain.Geometry (Units, divideRoundingUp, negateUnits, times)
import Domain.Primitive (strokeWidth)
import Features.Layout.Style
  ( Style
  , fontOf
  , settingsOf
  , sixteenthOfEm
  , strokeFor
  , textGapFor
  )

-- | The word padding, or more where it would leave the words' descenders
-- | within an em / 16 of the slant (review round 1, F1). Their lower-left
-- | corner, d right of the junction and h, the descent less the text
-- | gap, below it, is measured across the slant, an em / 16
-- | beyond half the stroke width, using the slant's normal.
-- | A lower junction moves the words and the slant's end together, so
-- | the margin holds at every step.
objectInset ∷ Style → Role → Units
objectInset style role = max settings.wordPadding leastInset
  where
  leastInset = divideRoundingUp across (2 * modifierDimensions.fall)
  across = times (2 * modifierDimensions.run) descenders
    <> times modifierDimensions.length width
    <> times (2 * modifierDimensions.length) (sixteenthOfEm settings)
  settings = settingsOf style
  descenders = (fontOf style).descent <> negateUnits (textGapFor style role)
  width = strokeWidth (strokeFor style role)
