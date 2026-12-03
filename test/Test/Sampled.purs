-- | Generated properties with their two sample sizes (P2-T04e ruling 4).
-- | The fast tier runs each at its small size and the slow tier at its
-- | full size, the size it had before the tiers. A property module states
-- | both sizes as named constants and gives its properties as a group,
-- | with the describes they sit in, so that both tiers name every test
-- | alike. It imports no `Test.Spec`, so both tiers can use it; the slow
-- | tier must reach every module that imports this one and is no spec
-- | module (scripts/tiers.mjs).
module Test.Sampled
  ( Sampled
  , SampledGroup
  , Sizes
  , defaultSizes
  , lawRuns
  , property
  , sampled
  , laws
  ) where

import Prelude

import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Test.QuickCheck (class Testable, quickCheckGen')
import Test.QuickCheck.Gen (Gen)

-- | A property: its test's name, its two sizes, and its check at a size.
type Sampled =
  { name ∷ String, small ∷ Int, full ∷ Int, check ∷ Int → Aff Unit }

-- | Properties under the path of describes they sit in, outermost first.
type SampledGroup = { path ∷ Array String, checks ∷ Array Sampled }

-- | A property's sizes in the fast tier and in the slow tier.
type Sizes = { small ∷ Int, full ∷ Int }

-- | `quickCheckGen`'s 100 runs, the size of every property that used it,
-- | and a tenth of that for the fast tier.
defaultSizes ∷ Sizes
defaultSizes = { small: 10, full: 100 }

-- | quickcheck-laws runs each law 1000 times and takes no size, so a law
-- | check runs at that size in both tiers.
lawRuns ∷ Int
lawRuns = 1000

-- | A generated property checked by QuickCheck at the tier's size.
property ∷ ∀ prop. Testable prop ⇒ Sizes → String → Gen prop → Sampled
property sizes name generator = sampled sizes name check
  where
  check runs = liftEffect (quickCheckGen' runs generator)

-- | A check of a sample of the tier's size.
sampled ∷ Sizes → String → (Int → Aff Unit) → Sampled
sampled sizes name check =
  { name, small: sizes.small, full: sizes.full, check }

-- | quickcheck-laws' checks, at its fixed size in both tiers.
laws ∷ String → Aff Unit → Sampled
laws name checks = sampled { small: lawRuns, full: lawRuns } name fixed
  where
  fixed _ = checks
