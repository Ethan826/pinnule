-- | Layout's time on generated analyses with coordinated modifiers (owner
-- | rulings R2 and R4 of the P2-T04b continuation), timed in this process
-- | around the layout alone, with the fixed metric and in EB Garamond:
-- |
-- | - every analysis of up to 25 written words in under 2 s: a sample of
-- |   `genCoordinated` (`Test.CoordinatedAnalysisGenerators`; two to five
-- |   conjuncts in each of two coordinations) kept to such analyses;
-- | - the generator's largest, two coordinations of five conjuncts
-- |   (`genManyCoordinated`; words of up to 30 code points, phrases nested
-- |   two deep), in under 5 s: a random sample, and beside it the three
-- |   slow cases review 3 found, made again from their seeds at generation
-- |   size 10.
-- |
-- | Before the scan skipped the steps that a lower bound rules out
-- | (`Features.Layout.CoordinationDepth`), such analyses took up to 83 s.
-- | A slow analysis is named in the failure, so that it can be drawn
-- | again.
module Test.Features.LayoutCoordinatedTimed
  ( layoutCoordinatedTimedSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Either (either, isRight)
import Data.String (Pattern(..), split)
import Data.Traversable (traverse)
import Domain.Grammar (Analysis)
import Effect (Effect)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style)
import Test.CoordinatedAnalysisGenerators
  ( genCoordinated
  , genManyCoordinated
  )
import Test.CoordinationLayout (checkedAll)
import Test.Deferred (deferred)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.LayoutFixtures (checkedStyle, fixtureSettings)
import Test.QuickCheck (mkSeed)
import Test.QuickCheck.Gen (Gen, evalGen, randomSample', suchThat)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

-- | How many analyses of up to 25 words each metric lays out.
shortSampleSize ∷ Int
shortSampleSize = 12

-- | How many of the largest analyses each metric lays out at random,
-- | beside the pinned ones.
largestSampleSize ∷ Int
largestSampleSize = 6

-- | The most written words an analysis held to the shorter time has.
mostShortWords ∷ Int
mostShortWords = 25

-- | The most a short analysis may take, in milliseconds.
shortBudget ∷ Number
shortBudget = 2000.0

-- | The most one of the largest may take, in milliseconds.
largestBudget ∷ Number
largestBudget = 5000.0

-- | The seeds of the slow cases review 3 found, and the generation size
-- | they were found at.
slowSeeds ∷ Array Int
slowSeeds = [ 903685793, 987654321, 777228871 ]

slowSize ∷ Int
slowSize = 10

-- | An analysis laid out: its sentence, whether it was drawn, and how
-- | long it took in milliseconds.
type Timed = { sentence ∷ String, drawn ∷ Boolean, milliseconds ∷ Number }

foreign import elapsedImpl ∷ Effect Number

layoutCoordinatedTimedSpec ∷ Spec Unit
layoutCoordinatedTimedSpec =
  describe "Features.Layout, generated coordinated modifiers, timed" do
    it "lays out each analysis of up to 25 words in under 2 s, fixed metric"
      $ withFixed (shortWithin shortBudget)
    it "lays out each analysis of up to 25 words in under 2 s, EB Garamond"
      $ withEbGaramond (shortWithin shortBudget)
    it "lays out each of the largest analyses in under 5 s, fixed metric"
      $ withFixed (largestWithin largestBudget)
    it "lays out each of the largest analyses in under 5 s, EB Garamond"
      $ withEbGaramond (largestWithin largestBudget)
  where
  withFixed timed = deferred \_ →
    either fail timed (checkedStyle fixtureSettings)
  withEbGaramond timed = deferred \_ →
    withGaramond (garamondSettings unit) \_ style → timed style

-- | Each sampled analysis of up to 25 words drawn within the budget.
shortWithin ∷ Number → Style → Aff Unit
shortWithin budget style = do
  sample ← liftEffect (randomSample' shortSampleSize genShort)
  timedAll budget style sample

-- | Each pinned and sampled largest analysis drawn within the budget.
largestWithin ∷ Number → Style → Aff Unit
largestWithin budget style = do
  sample ← liftEffect (randomSample' largestSampleSize genManyCoordinated)
  timedAll budget style (map pinned slowSeeds <> sample)

-- | The largest analysis made from the seed at the slow cases' size.
pinned ∷ Int → Analysis
pinned seed =
  evalGen genManyCoordinated { newSeed: mkSeed seed, size: slowSize }

-- | Analyses of two coordinations of up to 25 written words.
genShort ∷ Gen Analysis
genShort = genCoordinated `suchThat` shortEnough

shortEnough ∷ Analysis → Boolean
shortEnough analysis = wordCount analysis <= mostShortWords

-- | The words of the analysis's sentence, as written.
wordCount ∷ Analysis → Int
wordCount analysis = Array.length (split (Pattern " ") analysis.sentence)

-- | Each analysis drawn, none taking as long as the budget.
timedAll ∷ Number → Style → Array Analysis → Aff Unit
timedAll budget style analyses = do
  timings ← liftEffect (traverse (timedLayout style) analyses)
  Array.filter tooSlow timings `shouldEqual` []
  where
  tooSlow timed = not timed.drawn || timed.milliseconds >= budget

-- | The analysis laid out with the style, timed.
timedLayout ∷ Style → Analysis → Effect Timed
timedLayout style analysis = do
  start ← elapsedImpl
  let drawn = isRight (checkedAll style analysis)
  end ← elapsedImpl
  pure { sentence: analysis.sentence, drawn, milliseconds: end - start }
