-- | Layout's time on phrases nested to the supported depth (review round
-- | 4, F2). Each chain of `Test.PhraseTimingCases`, 32 phrases deep, is
-- | drawn through the public layout entry point in a child process that
-- | is killed after 20 seconds; it must finish, draw, and take well under
-- | a second, timed after its modules are loaded. Measuring each phrase's
-- | object again at every junction tried made the time double with each
-- | level (1.7 s at depth 10 and 6.3 s at 12 for the first chain, 4.1 s
-- | at 8 for the second), so at depth 32 such a layout is killed.
module Test.Features.LayoutPhraseTiming (layoutPhraseTimingSpec) where

import Prelude

import Effect (Effect)
import Effect.Class (liftEffect)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail)

-- | Whether the child finished, the case's outcome or why the child
-- | stopped, and the case's time in milliseconds.
type Timed = { finished ∷ Boolean, outcome ∷ String, milliseconds ∷ Number }

foreign import timedCaseImpl ∷ String → Int → Effect Timed

-- | How long the child may run, in milliseconds, before it is killed.
killedAfter ∷ Int
killedAfter = 20000

-- | Well under a second, in milliseconds.
budget ∷ Number
budget = 1000.0

layoutPhraseTimingSpec ∷ Spec Unit
layoutPhraseTimingSpec =
  describe "Features.Layout, phrases nested 32 deep, timed" do
    it "draws a chain of phrases, each with only, well under a second" do
      timedWithin "onlyChain"
    it "draws a chain of widened slots well under a second" do
      timedWithin "widenedChain"
  where
  timedWithin name = do
    timed ← liftEffect (timedCaseImpl name killedAfter)
    unless (drawnInTime timed) (fail (name <> ": " <> show timed))

-- | Whether the child finished and drew the case within the budget.
drawnInTime ∷ Timed → Boolean
drawnInTime timed = timed.finished && timed.outcome == "drawn"
  && timed.milliseconds < budget
