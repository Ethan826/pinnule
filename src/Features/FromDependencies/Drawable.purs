-- | Whether a reading can be drawn (P2-T06b ruling 2): a compound the
-- | grammar's smart constructors refuse (`Domain.Grammar.mkPredicate`,
-- | `Domain.Grammar.Modifier.mkNominal`), such as a shared object beside a
-- | part's own, makes the reading undrawable. The refusal is `no-reading`
-- | at the whole sentence; the bridge drops such a reading, and, when no
-- | reading is left, reports it in its place in ruling 3's order.
module Features.FromDependencies.Drawable
  ( drawable
  , noReading
  ) where

import Prelude

import Data.Bifunctor (lmap)
import Data.Either (Either)
import Data.Variant (Variant)
import Domain.Grammar.Coordination (CompoundErrors)
import Features.FromDependencies.Refusal
  ( Culprit(..)
  , Refusal
  , RefusalKind(..)
  )

-- | No reading of the sentence can be drawn.
noReading ∷ Refusal
noReading =
  { kind: NoReading
  , culprit: WholeSentence
  , says: "no reading of the sentence can be drawn"
  }

-- | The value the smart constructor builds, or `no-reading`.
drawable
  ∷ ∀ a b
  . (a → Either (Variant (CompoundErrors ())) b)
  → a
  → Either Refusal b
drawable build input = lmap (const noReading) (build input)
