-- | The rule for rays at the placements that move pieces down a slant or
-- | a principal, not along the line (the list in `Domain.Extent`'s
-- | header; P3-T02a ruling 3): such a move leaves u as it was, so no
-- | depth it chooses can clear a ray, and the pieces are drawn together
-- | only if no shape of one meets a ray of another, past its start, by
-- | an em / 16 (`Domain.Reserve`, `raysMet`); otherwise the placement is
-- | refused by name. A piece's own rays are its own concern. Phase 2's
-- | fragments carry no rays, so for them this is `overlayAll`.
module Features.Layout.Reserved
  ( overlayClear
  , raysClear
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Domain.Fragment (Anchors, Fragment, overlayAll)
import Domain.Reserve (raysMet)
import Features.Layout.Failure (LayoutFailure, reservedCrossed)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)

-- | The pieces drawn together with the anchors given, or the refusal
-- | naming the placement, when a shape of one meets a ray of another.
overlayClear
  ∷ Style
  → String
  → Anchors
  → NonEmptyArray Fragment
  → Either LayoutFailure Fragment
overlayClear style placement anchors pieces =
  overlayAll anchors pieces <$ raysClear style placement
    (NonEmptyArray.toArray pieces)

-- | Nothing, or the refusal naming the placement, when a shape of one of
-- | the pieces meets a ray of another.
raysClear ∷ Style → String → Array Fragment → Either LayoutFailure Unit
raysClear style placement pieces =
  if raysMet gap pieces then refused else Right unit
  where
  gap = sixteenthOfEm (settingsOf style)
  refused = Left (reservedCrossed { placement })
