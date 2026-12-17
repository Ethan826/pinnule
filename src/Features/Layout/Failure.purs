-- | What keeps layout from drawing a diagram: a word holding a character
-- | the font cannot measure (T04 ruling 2), a prepositional phrase whose
-- | first adverb of the whole phrase no offset can hang clear of the
-- | stroke that joins it to the junction (P2-T03, review round 4, F1),
-- | a placement that would put a shape across a ray reserved for a
-- | connector, which no move it makes can clear (P3-T02a ruling 3), or a
-- | relative clause whose connector cannot be hung
-- | (`Features.Layout.ConnectorFailure`, P3-T02b ruling 4). Each names
-- | what it is about, as the user wrote it or as layout places it.
module Features.Layout.Failure
  ( Unplaceable
  , ReservedCrossed
  , PlacementErrors
  , LayoutFailure
  , measured
  , unplaceable
  , reservedCrossed
  , unsupportedArm
  , connected
  ) where

import Data.Bifunctor (lmap)
import Data.Either (Either)
import Data.Variant (Variant, expand, inj)
import Domain.TextMetrics (MeasureErrors, Unmeasurable)
import Features.Layout.ConnectorFailure (ConnectorErrors)
import JS.BigInt (BigInt)
import Type.Proxy (Proxy(..))

-- | The phrase, its preposition and the object's words, and the adverb
-- | of the whole phrase that cannot be hung.
type Unplaceable = { phrase ∷ String, adverb ∷ String }

-- | The placement whose pieces would cross a reserved ray (the list in
-- | `Domain.Extent`'s header).
type ReservedCrossed = { placement ∷ String }

type PlacementErrors r =
  ( unplaceable ∷ Unplaceable
  , reservedCrossed ∷ ReservedCrossed
  , unsupportedArm ∷ { x ∷ BigInt, y ∷ BigInt }
  | ConnectorErrors r
  )

-- | Every way layout can fail.
type LayoutFailure = Variant (MeasureErrors (PlacementErrors ()))

-- | A measuring's failure as layout's.
measured ∷ ∀ a. Either Unmeasurable a → Either LayoutFailure a
measured = lmap (inj (Proxy ∷ Proxy "unmeasurable"))

unplaceable ∷ Unplaceable → LayoutFailure
unplaceable = inj (Proxy ∷ Proxy "unplaceable")

reservedCrossed ∷ ReservedCrossed → LayoutFailure
reservedCrossed = inj (Proxy ∷ Proxy "reservedCrossed")

-- | An arm run that does not follow a direction allowed for a fork.
unsupportedArm ∷ { x ∷ BigInt, y ∷ BigInt } → LayoutFailure
unsupportedArm = inj (Proxy ∷ Proxy "unsupportedArm")

-- | A connector's placing's failure as layout's.
connected
  ∷ ∀ a. Either (Variant (ConnectorErrors ())) a → Either LayoutFailure a
connected = lmap expand
