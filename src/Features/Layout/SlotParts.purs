-- | A slot and its words and branches individually, where they stand.
module Features.Layout.SlotParts (SlotParts) where

import Domain.Fragment (Fragment)

type SlotParts =
  { fragment ∷ Fragment, words ∷ Fragment, branches ∷ Array Fragment }
