-- | Bounds and clearance over generated analyses with prepositional
-- | phrases (P2-T03), each written out as JSON v2 and decoded back to the
-- | analysis it was written from (review round 1, F5), then validated,
-- | turned into diagrams by notation and laid out: phrases on nouns and
-- | on the verb among other modifiers,
-- | nested up to four deep, with adverbs of their prepositions and of the
-- | whole phrase, words of 1 to 30 code points. Every sample pairs a
-- | random analysis with one that reaches the limits, so each run checks
-- | a chain four phrases deep with both kinds of adverb at every level,
-- | with the fixed metric and the fixtures' settings and with EB Garamond
-- | and the reference settings.
module Test.Features.LayoutPhrasesGenerated
  ( layoutPhrasesGeneratedSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (bimap)
import Data.Either (Either(..), either)
import Data.Foldable (maximum)
import Data.Maybe (fromMaybe)
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Domain.Diagram (Branch(..), Diagram(..), PhraseBranch)
import Domain.Geometry (Units)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style)
import Features.Notation (diagrams)
import Test.Analyses (validated)
import Test.AnalysisEncoding (encodedAnalysis)
import Test.Format.AnalysisOutcome (decodedAnalysis)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutDiagrams (partBranches)
import Test.LayoutFixtures (drawn, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.PhraseAnalysisGenerators
  ( deepestPhrase
  , genBoundaryPhrases
  , genPhrases
  )
import Test.QuickCheck (Result, quickCheckGen, (===))
import Test.QuickCheck.Gen (Gen, randomSample')
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutPhrasesGeneratedSpec ∷ Spec Unit
layoutPhrasesGeneratedSpec = describe "Features.Layout, generated phrases" do
  it "every boundary analysis is four phrases deep, both adverbs at each" do
    sample ← liftEffect (randomSample' sampleSize genBoundaryPhrases)
    map reachOf sample `shouldEqual`
      Array.replicate sampleSize (Right { depth: deepestPhrase, both: true })
  it "bounds and clearance hold with the fixed metric" do
    liftEffect (quickCheckGen (fixedHolds <$> genPair))
  it "bounds and clearance hold in EB Garamond" do
    withGaramond garamondSettings \metrics style → liftEffect
      (quickCheckGen (garamondHolds metrics style <$> genPair))

-- | How many boundary analyses the reach is judged on.
sampleSize ∷ Int
sampleSize = 50

genPair ∷ Gen (Tuple Analysis Analysis)
genPair = Tuple <$> genBoundaryPhrases <*> genPhrases

-- | How many phrases deep the subject's branches go, and whether every
-- | phrase along the deepest chain has both kinds of adverb.
reachOf ∷ Analysis → Either String { depth ∷ Int, both ∷ Boolean }
reachOf analysis = reached <$> diagramsOf analysis
  where
  reached found = { depth: deepest found, both: Array.all bothKinds found }
  deepest found = fromMaybe 0 (maximum (map phraseDepth (branchesOf found)))
  branchesOf found = Array.concatMap subjectBranches found
  subjectBranches (ClauseDiagram baseline) = partBranches baseline.first
  bothKinds diagram = Array.all fullyModified
    (Array.concatMap chainOf (subjectBranches diagram))

diagramsOf ∷ Analysis → Either String (Array Diagram)
diagramsOf analysis =
  bimap show (NonEmptyArray.toArray <<< diagrams) (validated analysis)

-- | How many phrases deep a branch goes, counting itself.
phraseDepth ∷ Branch → Int
phraseDepth branch = case branch of
  Slant _ → 0
  Phrase phrase → oneDeeper (partBranches phrase.object)

-- | One more than the deepest of the branches.
oneDeeper ∷ Array Branch → Int
oneDeeper branches = 1 + fromMaybe 0 (maximum (map phraseDepth branches))

-- | The phrases of a chain, the branch first.
chainOf ∷ Branch → Array Branch
chainOf branch = case branch of
  Slant _ → []
  Phrase phrase → Array.cons branch (chainsBelow phrase.object)
  where
  chainsBelow object = Array.concatMap chainOf (partBranches object)

fullyModified ∷ Branch → Boolean
fullyModified branch = case branch of
  Slant _ → true
  Phrase phrase → bothAdverbs phrase

-- | Whether the phrase has an adverb of its preposition and one of
-- | itself.
bothAdverbs ∷ PhraseBranch → Boolean
bothAdverbs phrase = not (Array.null phrase.dependents)
  && not (Array.null phrase.phraseDependents)

fixedHolds ∷ Tuple Analysis Analysis → Result
fixedHolds (Tuple boundary random) = faultsOrReasons
  (traverse (throughFormat >=> drawn fixtureSettings) [ boundary, random ])
  (faultsOf referenceMetrics fixtureSettings.textGap)

garamondHolds ∷ TextMetrics → Style → Tuple Analysis Analysis → Result
garamondHolds metrics style (Tuple boundary random) = faultsOrReasons
  (traverse (throughFormat >=> drawnAll style) [ boundary, random ])
  (faultsOf metrics garamondSettings.textGap)

-- | The analysis written as JSON v2 and decoded, or why decoding did not
-- | give back the analysis it was written from.
throughFormat ∷ Analysis → Either String Analysis
throughFormat analysis = case decodedAnalysis (encodedAnalysis analysis) of
  Right decoded | decoded == analysis → Right decoded
  outcome → Left (changedBy outcome)
  where
  changedBy outcome = "format v2 changed the analysis: " <> show outcome

-- | No faults in any drawing, and no reason nothing was drawn.
faultsOrReasons
  ∷ Either String (Array (Array Drawing)) → (Drawing → Array String) → Result
faultsOrReasons outcome faults = either failed found outcome
  where
  failed reason = [ reason ] === []
  found drawings = Array.concatMap faults (Array.concat drawings) === []

-- | Bounds and clearance faults, under the metrics and the text gap.
faultsOf ∷ TextMetrics → Units → Drawing → Array String
faultsOf metrics textGap drawing = boundsFaults metrics drawing
  <> clearanceFaults metrics textGap drawing
