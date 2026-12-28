-- | A slot's or a fork's measuring as a line's part: its fragment, the
-- | stretches of its line it leaves undrawn, its words' box, and the
-- | branches a slot hangs from its words (`Features.Layout.LineMeasure`).
module Features.Layout.PartLines
  ( plainLine
  , forkLine
  , forkLowered
  ) where

import Prelude

import Data.Either (Either)
import Data.Maybe (Maybe(..))
import Domain.Fragment (lower)
import Domain.Geometry (Units)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Fork (ForkParts)
import Features.Layout.LineMeasure (Measured)
import Features.Layout.Slot (SlotParts)
import Features.Layout.Style (Style, settingsOf)

-- | A slot's measuring as a line's: its fragment, nothing undrawn.
plainLine
  ∷ Either LayoutFailure SlotParts → Either LayoutFailure Measured
plainLine found = plainMeasured <$> found

-- | A fork's measuring as a line's.
forkLine ∷ Either LayoutFailure ForkParts → Either LayoutFailure Measured
forkLine found = forkMeasured <$> found

-- | A fork's measuring as a line's, lowered to the height given, its
-- | extent built anew there.
forkLowered
  ∷ Style
  → Units
  → Either LayoutFailure ForkParts
  → Either LayoutFailure Measured
forkLowered style height found = loweredLine <<< forkMeasured <$> found
  where
  loweredLine measured = measured
    { fragment = lower (settingsOf style).bandHeight height measured.fragment
    }

plainMeasured ∷ SlotParts → Measured
plainMeasured parts =
  { fragment: parts.fragment
  , gaps: []
  , words: Just parts.words.bounds
  , branches: parts.branches
  }

forkMeasured ∷ ForkParts → Measured
forkMeasured found =
  { fragment: found.parts.fragment
  , gaps: found.gaps
  , words: Nothing
  , branches: []
  }
