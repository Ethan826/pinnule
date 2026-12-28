-- | How much work layout does on generated analyses with coordinated
-- | modifiers (owner rulings R2 and R4 of the P2-T04b continuation;
-- | P3-T01b ruling 1 and session ruling R1), with the fixed metric and in
-- | EB Garamond, on the fixed-seed samples of `Test.CoordinatedSamples`:
-- | analyses of up to 25 words, and the generator's largest with the
-- | three slow cases of P2-T04b review 3. Before the scan skipped the
-- | steps a lower bound rules out (`Features.Layout.CoordinationDepth`),
-- | such analyses took up to 83 s. Each test asserts two measures, neither
-- | a time on the clock:
-- |
-- | - Words measured (`Test.Counted`): each analysis must be drawn,
-- |   measuring at most its test's ceiling, twice the largest count at
-- |   P3-T01b's base, rounded up to two significant figures. The counts
-- |   are exact, the same on every run however loaded the machine, and
-- |   guard re-measuring. They cannot see the steps the scan hangs: a
-- |   mutant that restores the steps it skips leaves every count
-- |   unchanged, since each step reuses the objects kept by band shift
-- |   (`Features.Layout.ObjectCache`) and measures no word again.
-- | - A relative time, which does see those steps (session ruling R1): in
-- |   this process the sample and the reference workload
-- |   (`referenceSample`, phrases and no coordination) are each laid out
-- |   three times, interleaved, and the smallest sample time must be at
-- |   most K times the smallest reference time. Load slows both alike, so
-- |   the ratio depends little on it. K is three times the ratio measured
-- |   at the base, rounded up to a whole number.
-- |
-- | | Test | Largest count at the base | Ceiling | Base ratio | K |
-- | |---|---|---|---|---|
-- | | up to 25 words, fixed metric | 436 | 880 | 1.96 | 6 |
-- | | up to 25 words, EB Garamond | 436 | 880 | 0.769 | 3 |
-- | | the largest, fixed metric | 4040 | 8100 | 20.5 | 62 |
-- | | the largest, EB Garamond | 4040 | 8100 | 25.1 | 76 |
-- |
-- | The first row's base was 0.515, and K 2, until G4b (owner's ruling
-- | R14, 2026-12-27). G4b draws joined modifiers with the print's narrower
-- | gaps, so the conjuncts of the fixed metric's sample meet more often
-- | and the depth scan starts more often: 9 scans for 1 over the sample.
-- | Each step costs what it did and no word is measured twice, so the
-- | ceiling stays, and the ratio measured then, 1.96, is the new base. K
-- | is three times it, rounded up, by the rule above. The other rows
-- | stand as they were.
-- |
-- | A failure names each analysis over its ceiling, with its count, and
-- | gives the ratio measured. No time on the clock is asserted (P3-T01b
-- | ruling 3).
module Test.Features.LayoutCoordinatedTimed
  ( layoutCoordinatedTimedSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either, either)
import Data.Foldable (minimum)
import Data.Maybe (Maybe, maybe)
import Data.Traversable (traverse)
import Data.Variant (Variant)
import Domain.Grammar (Analysis)
import Domain.TextMetrics (TextMetrics)
import Effect (Effect)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Features.Layout.Style (Settings, Style, StyleErrors, mkStyle)
import Test.CoordinatedSamples (largestSample, referenceSample, shortSample)
import Test.CoordinationLayout (checkedAll)
import Test.Counted (Counted, countedCalls, countingWith)
import Test.Deferred (deferred)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.LayoutFixtures (fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | An analysis laid out: its sentence, "drawn" or why not, and how many
-- | words were measured for it.
type CountedLayout = { sentence ∷ String, outcome ∷ String, calls ∷ Int }

-- | Analyses laid out, and how long that took in milliseconds.
type TimedLayouts = { layouts ∷ Array CountedLayout, milliseconds ∷ Number }

-- | One round: the sample laid out, then the reference workload.
type Round = { sample ∷ TimedLayouts, reference ∷ TimedLayouts }

-- | What a test lays out, the most words any of it may measure, and the
-- | most its smallest time may be over the reference's smallest (K).
type Bounded =
  { analyses ∷ Unit → Array Analysis, ceiling ∷ Int, mostRatio ∷ Number }

-- | How many times the sample and the reference are each laid out.
rounds ∷ Int
rounds = 3

-- | The ceilings: twice the largest count at the base, rounded up to two
-- | significant figures; and each K, three times the base ratio rounded
-- | up (the table in the header).
shortFixed ∷ Bounded
shortFixed = { analyses: shortSample, ceiling: 880, mostRatio: 6.0 }

shortGaramond ∷ Bounded
shortGaramond = { analyses: shortSample, ceiling: 880, mostRatio: 3.0 }

largestFixed ∷ Bounded
largestFixed = { analyses: largestSample, ceiling: 8100, mostRatio: 62.0 }

largestGaramond ∷ Bounded
largestGaramond = { analyses: largestSample, ceiling: 8100, mostRatio: 76.0 }

foreign import elapsedImpl ∷ Effect Number

layoutCoordinatedTimedSpec ∷ Spec Unit
layoutCoordinatedTimedSpec =
  describe "Features.Layout, generated coordinated modifiers, work bounded"
    do
      it "lays out each analysis of up to 25 words within bounds, fixed metric"
        $ withFixed shortFixed
      it "lays out each analysis of up to 25 words within bounds, EB Garamond"
        $ withEbGaramond shortGaramond
      it "lays out each of the largest analyses within bounds, fixed metric"
        $ withFixed largestFixed
      it "lays out each of the largest analyses within bounds, EB Garamond"
        $ withEbGaramond largestGaramond
  where
  withFixed bounded = deferred \_ →
    within referenceMetrics fixtureSettings bounded
  withEbGaramond bounded = deferred \_ →
    withGaramond (garamondSettings unit) \metrics _ →
      within metrics (garamondSettings unit) bounded

-- | Each analysis drawn, none measuring more words than the ceiling, and
-- | the sample's smallest time at most K times the reference's.
within ∷ TextMetrics → Settings → Bounded → Aff Unit
within metrics settings bounded = do
  timed ← liftEffect (traverse timedRound (Array.replicate rounds unit))
  { over: Array.nub (Array.filter overCeiling (layoutsOf _.sample timed))
  , referenceUndrawn: Array.filter undrawn (layoutsOf _.reference timed)
  , withinRatio: maybe false (_ <= bounded.mostRatio) (ratioOf timed)
  , ratio: ratioOf timed
  }
    `shouldEqual`
      { over: []
      , referenceUndrawn: []
      , withinRatio: true
      , ratio: ratioOf timed
      }
  where
  analyses = bounded.analyses unit
  references = referenceSample unit
  timedRound _ = do
    sample ← timedLayouts metrics settings analyses
    reference ← timedLayouts metrics settings references
    pure { sample, reference }
  overCeiling counted = undrawn counted || counted.calls > bounded.ceiling
  undrawn counted = counted.outcome /= "drawn"

-- | Every round's layouts of the side given.
layoutsOf ∷ (Round → TimedLayouts) → Array Round → Array CountedLayout
layoutsOf side = Array.concatMap (_.layouts <<< side)

-- | The smallest sample time over the smallest reference time.
ratioOf ∷ Array Round → Maybe Number
ratioOf timed = ado
  sampleLeast ← minimum (map _.sample.milliseconds timed)
  referenceLeast ← minimum (map _.reference.milliseconds timed)
  in sampleLeast / referenceLeast

-- | The analyses laid out with the metric and the settings, each one's
-- | words measured counted, all of them timed together.
timedLayouts
  ∷ TextMetrics → Settings → Array Analysis → Effect TimedLayouts
timedLayouts metrics settings analyses = do
  start ← elapsedImpl
  layouts ← traverse (countedLayout metrics settings) analyses
  end ← elapsedImpl
  pure { layouts, milliseconds: end - start }

-- | The analysis laid out with the metric and the settings, the words it
-- | measured counted.
countedLayout ∷ TextMetrics → Settings → Analysis → Effect CountedLayout
countedLayout metrics settings analysis = withSentence <$> countedCalls
  drawnCounting
  where
  drawnCounting count = outcomeOf (countingWith count metrics) settings
    analysis

  withSentence ∷ Counted → CountedLayout
  withSentence counted =
    { sentence: analysis.sentence
    , outcome: counted.outcome
    , calls: counted.calls
    }

-- | "drawn" when every alternative is drawn, or why not.
outcomeOf ∷ TextMetrics → Settings → Analysis → String
outcomeOf metrics settings analysis = either identity (const "drawn") do
  style ← lmap show (mkStyle metrics settings ∷ Either Refusal Style)
  checkedAll style analysis

type Refusal = Variant (StyleErrors ())
