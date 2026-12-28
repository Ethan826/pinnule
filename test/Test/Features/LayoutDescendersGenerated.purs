-- | Bounds and clearance, descenders included (P2-T04d), over generated
-- | analyses: phrases nested with adverbs, coordinated modifiers, and
-- | compounds as forks, drawn with the reference settings, which put each
-- | level word on its line so its descenders cross it, and the fixed
-- | metric with descenders: four of the generators' five letters descend,
-- | and "g" and "y", which the coordinated generators add, some with ink
-- | well past their advance on either side. The oracle
-- | checks every slant hanging from a level word's line against that
-- | word's boxes.
module Test.Features.LayoutDescendersGenerated
  ( layoutDescendersGenerated
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either)
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Data.Variant (Variant)
import Domain.Geometry (fromInt)
import Domain.Grammar (Analysis)
import Domain.TextMetrics (TextMetrics)
import Effect.Class (liftEffect)
import Features.Layout (Crossed)
import Features.Layout.Style (Style, StyleErrors, mkStyle, settingsAt)
import Features.Notation (diagrams)
import Test.Analyses (validated)
import Test.CompoundAnalysisGenerators (genCompounds)
import Test.CoordinatedAnalysisGenerators (genCoordinated)
import Test.CoordinationChecks (drawingFaults)
import Test.CoordinationLayout (checkedOf)
import Test.Metrics (Ink, descendingMetrics)
import Test.PhraseAnalysisGenerators (genPhrases)
import Test.QuickCheck (Result, mkSeed, quickCheckGenWithSeed, (===))
import Test.Sampled (SampledGroup, Sizes, property, sampled)

layoutDescendersGenerated ∷ SampledGroup
layoutDescendersGenerated =
  { path: [ "Features.Layout, generated, with descenders" ]
  , checks:
      [ property sizes "phrases clear the descenders on their lines"
          (holds <$> genPhrases)
      , sampled regressionSizes "keeps the R13 phrase descender witness"
          fixedWitness
      , property sizes "coordinated modifiers clear the descenders"
          (holds <$> genCoordinated)
      , property sizes "forks' lines clear their descenders"
          (holds <$> genCompounds)
      ]
  }
  where
  fixedWitness runs = liftEffect
    (quickCheckGenWithSeed (mkSeed 1031051334) runs (holds <$> genPhrases))

-- | 100 analyses of each kind in the slow tier, and 4 in the fast tier,
-- | which draws each kind in about a second.
sizes ∷ Sizes
sizes = { small: 4, full: 100 }

regressionSizes ∷ Sizes
regressionSizes = { small: 1, full: 1 }

-- | Ink for six of the seven letters the generators write words from
-- | (`Test.LayoutGenerators`, `genLongWord` and `genInkedWord`; M has
-- | none): a from before its
-- | origin to past its advance, x within it, é shallow and from well
-- | before its origin, W from its middle to 240 past its advance, g and y
-- | deeper than the font's descent, as EB Garamond's are. No ink
-- | reaches more than 240 past an advance: ink reaching 270 past the end
-- | of the last word on a fork's upper line meets the arm leaving the
-- | line's end, which layout does not move. EB Garamond's combining low
-- | lines and retroflex hook (U+0332, U+0333, U+0322) reach 320 to 406
-- | past theirs at 1600; whether a fork's arms must clear descenders is
-- | an open question for the owner (P2-T04d handoff).
inks ∷ Array (Tuple String Ink)
inks =
  [ Tuple "a" { left: -300, right: 1100, depth: 320 }
  , Tuple "x" { left: 0, right: 960, depth: 200 }
  , Tuple "é" { left: -600, right: 400, depth: 60 }
  , Tuple "W" { left: 400, right: 1200, depth: 250 }
  , Tuple "g" { left: 0, right: 960, depth: 500 }
  , Tuple "y" { left: -200, right: 900, depth: 500 }
  ]

metrics ∷ TextMetrics
metrics = descendingMetrics inks

-- | No bounds or clearance fault in any alternative's drawing, and no
-- | reason nothing was drawn.
holds ∷ Analysis → Result
holds analysis = either failed found (drawingsOf analysis)
  where
  failed reason = [ reason ] === []
  found drawings = Array.concatMap faultsOf drawings === []

drawingsOf ∷ Analysis → Either String (Array Crossed)
drawingsOf analysis = do
  style ← lmap show checked
  valid ← lmap show (validated analysis)
  traverse (checkedOf style) (NonEmptyArray.toArray (diagrams valid))
  where
  checked =
    mkStyle metrics (settingsAt (fromInt 1600))
      ∷ Either (Variant (StyleErrors ())) Style

-- | Bounds, clearance and dashed-line faults, each oracle told the
-- | crossings layout recorded.
faultsOf ∷ Crossed → Array String
faultsOf = drawingFaults metrics (fromInt 225)
