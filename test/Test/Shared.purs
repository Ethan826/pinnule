-- | Fixtures built once per run and shared by every test that uses them
-- | (P2-T04e ruling 5). `once` keeps the first run's result of an action
-- | and gives it back on every later run, so a fixture defined at the top
-- | level as `once build` costs nothing at module load (ruling 6) and is
-- | built by the first test that needs it. Each `once` keeps its own
-- | result: define a shared fixture once, at the top level, and use that
-- | name.
module Test.Shared (once) where

import Effect (Effect)

foreign import once ∷ ∀ a. Effect a → Effect a
