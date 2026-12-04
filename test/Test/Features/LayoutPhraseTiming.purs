-- | Layout's time on phrases nested to the supported depth (review round
-- | 4, F2). Each chain of `Test.PhraseTimingCases`, 32 phrases deep, is
-- | drawn through the public layout entry point in a child process that
-- | is killed after 20 seconds; it must finish, draw, and take well under
-- | a second, timed after its modules are loaded. Measuring each phrase's
-- | object again at every junction tried made the time double with each
-- | level (1.7 s at depth 10 and 6.3 s at 12 for the first chain, 4.1 s
-- | at 8 for the second), so at depth 32 such a layout is killed.
-- |
-- | Coordinated phrases nested three levels deep
-- | (`Test.CoordinatedTimingCases`, P2-T04b review round 5, F3) are drawn
-- | the same way, under a second: an inner coordination's depth scan
-- | restarted at every step its outer one tries takes a power of the
-- | band period in the nesting depth.
module Test.Features.LayoutPhraseTiming (layoutPhraseTimingSpec) where

import Prelude

import Effect (Effect)
import Effect.Class (liftEffect)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail)

-- | Whether the child finished, the case's outcome or why the child
-- | stopped, and the case's time in milliseconds.
type Timed = { finished ∷ Boolean, outcome ∷ String, milliseconds ∷ Number }

foreign import timedCaseImpl ∷ String → String → Int → Effect Timed

-- | How long the child may run, in milliseconds, before it is killed.
killedAfter ∷ Int
killedAfter = 20000

-- | Well under a second, in milliseconds.
budget ∷ Number
budget = 1000.0

layoutPhraseTimingSpec ∷ Spec Unit
layoutPhraseTimingSpec = do
  describe "Features.Layout, phrases nested 32 deep, timed" do
    it "draws a chain of phrases, each with only, well under a second" do
      timedWithin phraseCases "onlyChain"
    it "draws a chain of widened slots well under a second" do
      timedWithin phraseCases "widenedChain"
  describe "Features.Layout, coordinated phrases nested, timed" do
    it "draws \"I sat for apples and by me.\" three levels deep in a second"
      do
        timedWithin coordinatedCases "applesNested"
  where
  phraseCases = "Test.PhraseTimingCases"
  coordinatedCases = "Test.CoordinatedTimingCases"
  timedWithin cases name = do
    timed ← liftEffect (timedCaseImpl cases name killedAfter)
    unless (drawnInTime timed) (fail (name <> ": " <> show timed))

-- | Whether the child finished and drew the case within the budget.
drawnInTime ∷ Timed → Boolean
drawnInTime timed = timed.finished && timed.outcome == "drawn"
  && timed.milliseconds < budget
