-- | How many words layout measures on phrases nested to the supported
-- | depth (review round 4, F2; P3-T01b ruling 1). Each chain of
-- | `Test.PhraseTimingCases`, 32 phrases deep, is drawn through the public
-- | layout entry point in a child process that is killed after 20
-- | seconds, each word whose advance is asked for counted
-- | (`Test.Counted`); it must finish, draw, and measure at most its
-- | ceiling. Measuring each phrase's object again at every junction tried
-- | made the time double with each level (1.7 s at depth 10 and 6.3 s at
-- | 12 for the first chain, 4.1 s at 8 for the second), so at depth 32
-- | such a layout is killed, and at a smaller depth its count is many
-- | times the ceiling.
-- |
-- | Coordinated phrases nested three levels deep
-- | (`Test.CoordinatedTimingCases`, P2-T04b review round 5, F3) are drawn
-- | the same way: an inner coordination's depth scan restarted at every
-- | step its outer one tries measures a power of the band period in the
-- | nesting depth more.
-- |
-- | The fixed metrics and the layout are deterministic, so each count is
-- | the same on every run, however loaded the machine; the 20 s kill is a
-- | guard against a layout that never ends, and no time is asserted. Each
-- | ceiling is twice the count measured at P3-T01b's base, rounded up to
-- | two significant figures:
-- |
-- | | Case | Count at the base | Ceiling |
-- | |---|---|---|
-- | | `onlyChain` | 1066 | 2200 |
-- | | `widenedChain` | 478 | 960 |
-- | | `applesNested` | 3009 | 6100 |
-- |
-- | The mutants tried on 2026-12-10 (P3-T02b, carrying P3-T01b's Codex
-- | gate, F3), each made in place and reverted:
-- |
-- | | Case | Mutant | Guard |
-- | |---|---|---|
-- | | `applesNested` | cache off | ceiling (12220 words) |
-- | | `applesNested` | scan off | none: passes |
-- | | `onlyChain`, `widenedChain` | cache off | none: pass |
-- |
-- | Cache off: `ObjectCache.keptShifted` keeps nothing, so each object is
-- | measured again at every step. Scan off: `CoordinationDepth.screened`
-- | rules no step out, so every step is hung.
-- |
-- | No mutant yet found makes `onlyChain` or `widenedChain` fail: the
-- | cache is not the work they guard. Finding theirs is left open.
-- |
-- | G2a also draws `onlyChain` at 16000. It measures 1066 words. A
-- | junction search that measures every step from its lower bound
-- | measures 37856. At that size the coordination case measures 30009
-- | because the cache period rises from 100 to 1000. With the G2b marks
-- | it measures 4359 at that size, within the same ceiling as at 1600.
-- | G2c includes the guaranteed minimum extent of the object's word and
-- | the tail in the scan's bound. The count falls to 2289 at 16000.
module Test.Features.LayoutPhraseTiming (layoutPhraseTimingSpec) where

import Prelude

import Effect (Effect)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail)

-- | Whether the child finished, the case's outcome or why the child
-- | stopped, and how many words the case measured.
type ChildCounted = { finished ∷ Boolean, outcome ∷ String, calls ∷ Int }

-- | A case: its module, its name, and the most words it may measure.
type Case = { cases ∷ String, name ∷ String, ceiling ∷ Int }

foreign import countedCaseImpl
  ∷ String → String → Int → Effect ChildCounted

-- | How long the child may run, in milliseconds, before it is killed.
killedAfter ∷ Int
killedAfter = 20000

-- | The ceilings (the table in the header).
onlyChainCeiling ∷ Int
onlyChainCeiling = 2200

widenedChainCeiling ∷ Int
widenedChainCeiling = 960

applesNestedCeiling ∷ Int
applesNestedCeiling = 6100

layoutPhraseTimingSpec ∷ Spec Unit
layoutPhraseTimingSpec = do
  describe "Features.Layout, phrases nested 32 deep, words measured" do
    it "draws a chain of phrases, each with only, within its count" do
      countedWithin
        { cases: phraseCases, name: "onlyChain", ceiling: onlyChainCeiling }
    it "draws a chain of widened slots within its count" do
      countedWithin
        { cases: phraseCases
        , name: "widenedChain"
        , ceiling: widenedChainCeiling
        }
    it "keeps the same budgets for the nested junction searches at 16000" do
      countedWithin
        { cases: phraseCases
        , name: "onlyChainAtProductionSize"
        , ceiling: onlyChainCeiling
        }
  describe coordinatedName do
    it "draws \"I sat for apples and by me.\" three deep within its count"
      do
        countedWithin
          { cases: coordinatedCases
          , name: "applesNested"
          , ceiling: applesNestedCeiling
          }
    it "keeps the nested coordination within the same count at 16000" do
      countedWithin
        { cases: coordinatedCases
        , name: "applesNestedAtProductionSize"
        , ceiling: applesNestedCeiling
        }
  where
  coordinatedName =
    "Features.Layout, coordinated phrases nested, counted in a child process"
  phraseCases = "Test.PhraseTimingCases"
  coordinatedCases = "Test.CoordinatedTimingCases"

-- | The case drawn in a child process, measuring at most its ceiling.
countedWithin ∷ Case → Aff Unit
countedWithin timingCase = do
  counted ← liftEffect
    (countedCaseImpl timingCase.cases timingCase.name killedAfter)
  unless (drawnWithin timingCase.ceiling counted)
    (fail (timingCase.name <> ": " <> show counted))

-- | Whether the child finished and drew the case within the ceiling.
drawnWithin ∷ Int → ChildCounted → Boolean
drawnWithin ceiling counted = counted.finished && counted.outcome == "drawn"
  && counted.calls <= ceiling
