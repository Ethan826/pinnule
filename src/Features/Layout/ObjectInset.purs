-- | How far right of a phrase's junction its object's words start at
-- | least (`Features.Layout.Junction`, `Features.Layout.PhraseParts`).
module Features.Layout.ObjectInset (objectInset) where

import Prelude

import Domain.Diagram (Role)
import Domain.Geometry (Units, divideRoundingUp, negateUnits, times)
import Domain.Primitive (strokeWidth)
import Features.Layout.Style
  ( Style
  , fontOf
  , settingsOf
  , sixteenthOfEm
  , strokeFor
  )
import Features.Layout.TextBox (slopeFall, slopeLength, slopeRun)

-- | The word padding, or more where it would leave the words' descenders
-- | within an em / 16 of the slant (review round 1, F1). Their lower-left
-- | corner, d right of the junction and h, the descent less the text
-- | gap, below it, lies (3 h - 4 d) / 5 across the slant, an em / 16
-- | beyond the stroke's half width: 8 d ≥ 6 h + 5 width + 10 (em / 16).
-- | A lower junction moves the words and the slant's end together, so
-- | the margin holds at every step.
objectInset ∷ Style → Role → Units
objectInset style role = max settings.wordPadding leastInset
  where
  leastInset = divideRoundingUp across (2 * slopeFall)
  across = times (2 * slopeRun) descenders
    <> times slopeLength width
    <> times (2 * slopeLength) (sixteenthOfEm settings)
  settings = settingsOf style
  descenders = (fontOf style).descent <> negateUnits settings.textGap
  width = strokeWidth (strokeFor style role)
