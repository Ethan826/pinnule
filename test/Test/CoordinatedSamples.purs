-- | The analyses `Test.Features.LayoutCoordinatedTimed` lays out, each
-- | set drawn from a fixed seed, so that it is the same on every run
-- | (P3-T01b ruling 1, session ruling R1):
-- |
-- | - `shortSample`: analyses of up to 25 written words, a sample of
-- |   `genCoordinated` (`Test.CoordinatedAnalysisGenerators`; two to five
-- |   conjuncts in each of two coordinations) kept to such analyses;
-- | - `largestSample`: the generator's largest, two coordinations of five
-- |   conjuncts (`genManyCoordinated`; words of up to 30 code points,
-- |   phrases nested two deep), the three slow cases P2-T04b review 3
-- |   found, made again from their seeds at generation size 10, then a
-- |   sample;
-- | - `referenceSample`: the reference workload the coordinated samples
-- |   are timed against, analyses with prepositional phrases and no
-- |   coordination (`genPhrases`, `Test.PhraseAnalysisGenerators`), so no
-- |   coordinated modifier's depth scan runs in it.
-- |
-- | Each is a function of `unit`, so that a test, not the import, makes it.
module Test.CoordinatedSamples
  ( shortSample
  , largestSample
  , referenceSample
  ) where

import Prelude

import Data.Array as Array
import Data.String (Pattern(..), split)
import Domain.Grammar (Analysis)
import Test.CoordinatedAnalysisGenerators
  ( genCoordinated
  , genManyCoordinated
  )
import Test.PhraseAnalysisGenerators (genPhrases)
import Test.QuickCheck (mkSeed)
import Test.QuickCheck.Gen (Gen, evalGen, sample, suchThat)

-- | How many analyses of up to 25 words are laid out.
shortSampleSize ∷ Int
shortSampleSize = 12

-- | How many of the largest analyses are laid out from the sample, beside
-- | the pinned ones.
largestSampleSize ∷ Int
largestSampleSize = 6

-- | How many analyses the reference workload lays out.
referenceSize ∷ Int
referenceSize = 48

-- | The most written words an analysis of the shorter sample has.
mostShortWords ∷ Int
mostShortWords = 25

-- | The seeds the samples are drawn from.
shortSeed ∷ Int
shortSeed = 20261209

largestSeed ∷ Int
largestSeed = 20261210

referenceSeed ∷ Int
referenceSeed = 20261211

-- | The seeds of the slow cases review 3 found, and the generation size
-- | they were found at.
slowSeeds ∷ Array Int
slowSeeds = [ 903685793, 987654321, 777228871 ]

slowSize ∷ Int
slowSize = 10

-- | The sample of analyses of up to 25 words.
shortSample ∷ Unit → Array Analysis
shortSample _ = sample (mkSeed shortSeed) shortSampleSize genShort

-- | The pinned largest analyses, then the sample of them.
largestSample ∷ Unit → Array Analysis
largestSample _ = map pinned slowSeeds
  <> sample (mkSeed largestSeed) largestSampleSize genManyCoordinated

-- | The reference workload: analyses with phrases and no coordination.
referenceSample ∷ Unit → Array Analysis
referenceSample _ = sample (mkSeed referenceSeed) referenceSize genPhrases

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
