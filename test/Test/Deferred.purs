-- | A test's action built when the test runs, not when its spec tree is
-- | built (P2-T04e ruling 6). PureScript is strict: in
-- | `it "draws" (drawn settings analysis `shouldEqual` expected)` the
-- | drawing is made, and compared, while the module loads, before the
-- | runner starts its clock. `it "draws" $ deferred \_ → …` makes it when
-- | the test runs. scripts/module-load.mjs reports a test module that
-- | calls into a working layer while it loads.
module Test.Deferred (deferred) where

import Prelude

import Effect.Aff (Aff)

-- | The action the function builds, built when it runs.
deferred ∷ ∀ a. (Unit → Aff a) → Aff a
deferred build = pure unit >>= build
