-- | The settings of `Test.Features.LayoutPhraseOffset`'s fixtures: the
-- | reference settings at 1600 and the variants its reviewers asked for.
-- | Each is made when a check asks for it, not while a module loads
-- | (P2-T04e ruling 6).
module Test.Features.LayoutPhraseOffsetSettings
  ( reference
  , lowHang
  , narrowGaps
  , heavyLight
  ) where

import Prelude

import Domain.Geometry (fromInt)
import Features.Layout.Style (Settings, settingsAt)

-- | The reference settings at 1600.
reference ∷ Unit → Settings
reference _ = settingsAt (fromInt 1600)

-- | The reference settings with a text gap of 400 and a hang gap of 80.
lowHang ∷ Unit → Settings
lowHang _ = (reference unit) { textGap = fromInt 400, hangGap = fromInt 80 }

-- | A light stroke of 76 and text and hang gaps of 76 (round 3, F2).
narrowGaps ∷ Unit → Settings
narrowGaps _ = settings
  { textGap = fromInt 76
  , hangGap = fromInt 76
  , lines = settings.lines
      { secondary = settings.lines.secondary { width = fromInt 76 } }
  }
  where
  settings = reference unit

-- | A text gap of 400, a hang gap of 76, a word padding of 1 and a light
-- | stroke of 150.
heavyLight ∷ Unit → Settings
heavyLight _ = settings
  { textGap = fromInt 400
  , hangGap = fromInt 76
  , wordPadding = fromInt 1
  , lines = settings.lines
      { secondary = settings.lines.secondary { width = fromInt 150 } }
  }
  where
  settings = reference unit
