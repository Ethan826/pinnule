-- | What keeps layout from drawing a diagram: a word holding a character
-- | the font cannot measure (T04 ruling 2), or a prepositional phrase
-- | whose first adverb of the whole phrase no offset can hang clear of
-- | the stroke that joins it to the junction (P2-T03, review round 4,
-- | F1). Each names what it is about, as the user wrote it.
module Features.Layout.Failure
  ( Unplaceable
  , PlacementErrors
  , LayoutFailure
  , measured
  , unplaceable
  ) where

import Data.Bifunctor (lmap)
import Data.Either (Either)
import Data.Variant (Variant, inj)
import Domain.TextMetrics (MeasureErrors, Unmeasurable)
import Type.Proxy (Proxy(..))

-- | The phrase, its preposition and the object's words, and the adverb
-- | of the whole phrase that cannot be hung.
type Unplaceable = { phrase ∷ String, adverb ∷ String }

type PlacementErrors r = (unplaceable ∷ Unplaceable | r)

-- | Every way layout can fail.
type LayoutFailure = Variant (MeasureErrors (PlacementErrors ()))

-- | A measuring's failure as layout's.
measured ∷ ∀ a. Either Unmeasurable a → Either LayoutFailure a
measured = lmap (inj (Proxy ∷ Proxy "unmeasurable"))

unplaceable ∷ Unplaceable → LayoutFailure
unplaceable = inj (Proxy ∷ Proxy "unplaceable")
