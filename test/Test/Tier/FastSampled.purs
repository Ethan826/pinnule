-- | The fast tier's generated properties, each at its small size
-- | (P2-T04e ruling 4).
module Test.Tier.FastSampled (smallChecks, smallGroup) where

import Prelude

import Data.Foldable (foldr, for_)
import Test.Deferred (deferred)
import Test.Sampled (Sampled, SampledGroup)
import Test.Spec (Spec, describe, it)

-- | The group's properties at their small sizes, in the describe the
-- | caller is in.
smallChecks ∷ SampledGroup → Spec Unit
smallChecks group = for_ group.checks atSmall

-- | The group's properties at their small sizes, under its describes.
smallGroup ∷ SampledGroup → Spec Unit
smallGroup group = foldr describe (smallChecks group) group.path

atSmall ∷ Sampled → Spec Unit
atSmall property = it property.name (deferred checkSmall)
  where
  checkSmall _ = property.check property.small
