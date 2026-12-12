-- | The complements' specs in the fast tier (P3-T01): decoding and its
-- | refusals, the smart constructor's refusals, the notation rules,
-- | layout's divider and its room, the generated properties at their
-- | small sizes, and the Phase 3 corpus rows the tranche draws.
module Test.ComplementSpecs (complementSpecs) where

import Prelude

import Test.CorpusHashes (corpusHashesSpec)
import Test.CorpusPhaseThree (corpusPhaseThreeSpec)
import Test.Domain.AttributeAppositives (attributeAppositivesSpec)
import Test.Features.LayoutComplementClearance
  ( layoutComplementClearanceSpec
  )
import Test.Features.LayoutComplements (layoutComplementsSpec)
import Test.Features.LayoutComplementsGenerated
  ( layoutComplementsGenerated
  )
import Test.Features.NotationComplements (notationComplementsSpec)
import Test.Format.AnalysisComplements (analysisComplementsSpec)
import Test.Format.AnalysisComplementsBesideShared
  ( analysisComplementsBesideSharedSpec
  )
import Test.Format.AnalysisObjectiveBesideShared
  ( analysisObjectiveBesideSharedSpec
  )
import Test.Spec (Spec)
import Test.Tier.FastSampled (smallGroup)

complementSpecs ∷ Spec Unit
complementSpecs = do
  attributeAppositivesSpec
  analysisComplementsSpec
  analysisObjectiveBesideSharedSpec
  analysisComplementsBesideSharedSpec
  notationComplementsSpec
  layoutComplementsSpec
  layoutComplementClearanceSpec
  smallGroup layoutComplementsGenerated
  corpusPhaseThreeSpec
  corpusHashesSpec
