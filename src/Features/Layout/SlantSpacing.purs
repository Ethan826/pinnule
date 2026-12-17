-- | The exact gaps that place words and successive modifier slants.
module Features.Layout.SlantSpacing
  ( wordSteps
  , offSlant
  , dropBelowLine
  , attachmentSpacing
  ) where

import Prelude

import Domain.Diagram (Role)
import Domain.Geometry (Units, divideRoundingUp, negateUnits, times)
import Domain.Primitive (strokeWidth)
import Domain.Slope (modifierDimensions)
import Features.Layout.Style
  ( Style
  , fontOf
  , settingsOf
  , sixteenthOfEm
  , strokeFor
  )

-- | The first lattice step where the word's top clears the line by the
-- | required drop. The highest corner lies fall × steps minus
-- | run × (text gap + ascent) / length below the attachment.
wordSteps ∷ Style → Units
wordSteps style = divideRoundingUp rise
  (modifierDimensions.length * modifierDimensions.fall)
  where
  rise = times modifierDimensions.length (dropBelowLine style)
    <> times modifierDimensions.run (offSlant style <> (fontOf style).ascent)

-- | The text gap rounded up to whole normal steps, each one slope
-- | length, so the label starts on a whole point.
offSlant ∷ Style → Units
offSlant style =
  times modifierDimensions.length
    (divideRoundingUp (settingsOf style).textGap modifierDimensions.length)

-- | The attachment gap also keeps parallel text boxes clear of each
-- | other and the next stroke clear of the previous box. The distance
-- | across the slant is the separation along the baseline multiplied
-- | by fall / length. Doubling keeps half the stroke width exact.
attachmentSpacing ∷ Style → Role → Units
attachmentSpacing style role = max settings.attachmentGap
  (max textSpacing strokeSpacing)
  where
  settings = settingsOf style
  font = fontOf style
  width = strokeWidth (strokeFor style role)
  textSpacing = divideRoundingUp
    (times modifierDimensions.length (font.ascent <> font.descent))
    modifierDimensions.fall
  reach = offSlant style <> font.ascent
  strokeSpacing = divideRoundingUp
    ( times (2 * modifierDimensions.length) reach <> times
        modifierDimensions.length
        width
    )
    (2 * modifierDimensions.fall)

-- | How far below the center of the line a slant hangs from its word's
-- | text box must begin (T04b ruling 2), and a leg from it its top
-- | (P2-T02, review round 1, F4): at least the hang gap, and at least an
-- | em / 16 below the descenders of the words on that line, which stand
-- | the text gap above its center and reach descent - text gap below it.
dropBelowLine ∷ Style → Units
dropBelowLine style = max settings.hangGap
  (descent <> negateUnits settings.textGap <> sixteenthOfEm settings)
  where
  settings = settingsOf style
  descent = (fontOf style).descent
