-- | The text metrics and spacing used to write a fork's joiner labels.
module Features.Layout.ForkWritten (labelOf, spacingOf) where

import Prelude

import Data.Either (Either)
import Data.Foldable (foldl)
import Domain.Diagram (Fork)
import Domain.Geometry (halfRoundedUp, times)
import Domain.Primitive (strokeWidth)
import Features.Layout.Failure (LayoutFailure, measured)
import Features.Layout.ForkLabels (Label, Spacing)
import Features.Layout.Style
  ( Style
  , descendersOf
  , settingsOf
  , sixteenthOfEm
  , sizeOf
  , strokeFor
  , tallLetterOf
  )

-- | A correlative's dashed line in sixteenths of an em: half an em
-- | (owner ruling R2 (b)). The print shows several dots (HL p. 39).
linkSixteenths ∷ Int
linkSixteenths = 8

-- | The margins the fork keeps (`Features.Layout.ForkLabels`).
spacingOf ∷ Style → Fork → Spacing
spacingOf style fork =
  { hair: sixteenthOfEm settings
  , halfLine: halfRoundedUp lineWidth
  , halfJoiner: halfRoundedUp (strokeWidth (strokeFor style fork.joinerRole))
  , lineWidth
  , link: times linkSixteenths (sixteenthOfEm settings)
  }
  where
  settings = settingsOf style
  lineWidth = strokeWidth (strokeFor style fork.role)

-- | A label's text and size, or the character the font cannot measure.
labelOf ∷ Style → Boolean → String → Either LayoutFailure Label
labelOf style ink text = do
  size ← measured (sizeOf style text)
  boxes ← if ink then measured (descendersOf style text) else pure []
  pure { text, size: if ink then inkSize size boxes else size }
  where
  inkSize size boxes = size
    { ascent = tallLetterOf style
    , descent = foldl max mempty (map _.depth boxes)
    }
