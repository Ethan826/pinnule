-- | The fast tier (P2-T04e ruling 1), `npm run test`: unit tests, the
-- | corpus, the gallery and previews, golden and worked cases, and
-- | generated properties at their small sample sizes. Run it while
-- | iterating and for each mutant.
module Test.Tier.Fast (fastSpec) where

import Prelude

import Test.Cli (cliSpec)
import Test.Conllu.Specs (conlluSpecs)
import Test.Corpus (corpusSpec)
import Test.ComplementSpecs (complementSpecs)
import Test.ConnectorSpecs (connectorSpecs)
import Test.CorpusPlain (corpusPlainSpec)
import Test.DrawingChecksCurves (drawingChecksCurvesSpec)
import Test.Format.SvgCurve (svgCurveSpec)
import Test.Domain.DiagramLabels (diagramLabelsSpec)
import Test.Domain.Font (fontSpec)
import Test.DrawingChecksDescenders (drawingChecksDescendersSpec)
import Test.DrawingChecksSpec (drawingChecksSpec)
import Test.Features.Layout (layoutSpec)
import Test.Features.LayoutSlopeBoundaries (layoutSlopeBoundariesSpec)
import Test.Features.LayoutSlopePolygons (layoutSlopePolygonsSpec)
import Test.Features.LayoutSlopeTextProperties (slopeTextProperties)
import Test.Features.LayoutAppositivesGenerated
  ( layoutAppositivesGenerated
  )
import Test.Features.LayoutClosingParenthesis
  ( layoutClosingParenthesisSpec
  )
import Test.Features.LayoutComposition (layoutCompositionSpec)
import Test.Features.LayoutSlotFragment (layoutSlotFragmentSpec)
import Test.Features.LayoutCompoundAppositivePlaces
  ( layoutCompoundAppositivePlacesSpec
  )
import Test.Features.LayoutCompoundAppositives
  ( layoutCompoundAppositivesSpec
  )
import Test.Features.LayoutNamesDrawn (layoutNamesDrawnSpec)
import Test.Features.LayoutParentheses (layoutParenthesesSpec)
import Test.Features.LayoutAppositiveCounts (layoutAppositiveCountsSpec)
import Test.Features.LayoutAppositiveParentheses
  ( layoutAppositiveParenthesesSpec
  )
import Test.Features.LayoutAppositiveMeasured
  ( layoutAppositiveMeasuredSpec
  )
import Test.Features.LayoutAppositivePlaces (layoutAppositivePlacesSpec)
import Test.Features.LayoutAppositives (layoutAppositivesSpec)
import Test.Features.LayoutCoordinated (layoutCoordinatedSpec)
import Test.Features.LayoutCoordinatedCount (layoutCoordinatedCountSpec)
import Test.Features.LayoutCoordinatedCrossings
  ( layoutCoordinatedCrossingsSpec
  )
import Test.Features.LayoutCoordinatedDepth (layoutCoordinatedDepthSpec)
import Test.Features.LayoutCoordinatedNested (layoutCoordinatedNestedSpec)
import Test.Features.LayoutCoordinatedScan (layoutCoordinatedScanSpec)
import Test.Features.LayoutCoordinatedSpacing
  ( layoutCoordinatedSpacingSpec
  )
import Test.Features.LayoutDescenders (layoutDescendersSpec)
import Test.Features.LayoutDescendersBounds (layoutDescendersBoundsSpec)
import Test.Features.LayoutDescendersGenerated (layoutDescendersGenerated)
import Test.Features.LayoutDescendersLine (layoutDescendersLineSpec)
import Test.Features.LayoutForkChain (layoutForkChainSpec)
import Test.Features.LayoutForkDescenders (layoutForkDescendersSpec)
import Test.Features.LayoutForkLink (layoutForkLinkSpec)
import Test.Features.LayoutForkMargins (layoutForkMarginsSpec)
import Test.Features.LayoutForkSpacing (layoutForkSpacingSpec)
import Test.Features.LayoutForkStacking (layoutForkStackingSpec)
import Test.Features.LayoutForkWorked (layoutForkWorkedSpec)
import Test.Features.LayoutForks (layoutForksSpec)
import Test.Features.LayoutForksGenerated (layoutForksGenerated)
import Test.Features.LayoutGeometry (layoutGeometrySpec)
import Test.Features.LayoutJunctionFloor (layoutJunctionFloorSpec)
import Test.Features.LayoutJunctions (layoutJunctionsSpec)
import Test.Features.LayoutLegRoles (layoutLegRolesSpec)
import Test.Features.LayoutLegs (layoutLegsSpec)
import Test.Features.LayoutLegsGenerated (layoutLegsGenerated)
import Test.Features.LayoutMeasure (layoutMeasureSpec)
import Test.Features.LayoutObjectCache (layoutObjectCacheSpec)
import Test.Features.LayoutMarks (layoutMarksSpec)
import Test.Features.LayoutOnTheLine (layoutOnTheLineSpec)
import Test.Features.LayoutPhraseAdverbs (layoutPhraseAdverbsSpec)
import Test.Features.LayoutPhraseInset (layoutPhraseInsetSpec)
import Test.Features.LayoutPhraseOffset (layoutPhraseOffsetSpec)
import Test.Features.LayoutPhrasePacking (layoutPhrasePackingSpec)
import Test.Features.LayoutPhrasePrint (layoutPhrasePrintSpec)
import Test.Features.LayoutPrintObjects (layoutPrintObjectsSpec)
import Test.Features.LayoutPhraseTiming (layoutPhraseTimingSpec)
import Test.Features.LayoutPhraseUnplaceable (layoutPhraseUnplaceableSpec)
import Test.Features.LayoutPhraseWidened (layoutPhraseWidenedSpec)
import Test.Features.LayoutPhrases (layoutPhrasesSpec)
import Test.Features.LayoutNamesGenerated (layoutNamesGenerated)
import Test.Features.LayoutPhrasesGenerated (layoutPhrasesGenerated)
import Test.Features.LayoutPropertiesSpec (layoutPropertiesSpec)
import Test.Features.LayoutRemeasured (layoutRemeasuredSpec)
import Test.Features.LayoutRules (layoutRulesSpec)
import Test.Features.LayoutSettings (layoutSettingsSpec)
import Test.Features.LayoutStyle (layoutStyleSpec)
import Test.Features.Notation (notationSpec)
import Test.Features.NotationAppositives (notationAppositivesSpec)
import Test.Features.NotationCoordinated (notationCoordinatedSpec)
import Test.Features.NotationNames (notationNamesSpec)
import Test.Features.NotationPhrases (notationPhrasesSpec)
import Test.Features.NotationProperties (notationProperties)
import Test.Features.StyleRelations (styleRelationsSpec)
import Test.Features.Validate (validateSpec)
import Test.Features.ValidateCompounds (validateCompoundsSpec)
import Test.Features.ValidateNames (validateNamesSpec)
import Test.Features.ValidateProperties (validateProperties)
import Test.Format.Analysis (analysisSpec)
import Test.Format.AnalysisAppositives (analysisAppositivesSpec)
import Test.Format.AnalysisCompoundAppositives
  ( analysisCompoundAppositivesSpec
  )
import Test.Format.AnalysisNames (analysisNamesSpec)
import Test.Format.Base64 (base64Spec)
import Test.Format.Descenders (descendersDecodingSpec)
import Test.Format.Embedding (embeddingDecodingSpec)
import Test.Format.Gallery (gallerySpec)
import Test.Format.Json (jsonSpec)
import Test.Format.Metrics (metricsDecodingSpec)
import Test.Format.Svg (svgSpec)
import Test.MetricsSpec (metricsSpec)
import Test.OverlapSpec (overlapSpec)
import Test.PrintInk (printInkSpec)
import Test.Previews (previewsSpec)
import Test.Program.Command (commandSpec)
import Test.Program.EmbedFont (embedFontSpec)
import Test.Runtime.Files (filesSpec)
import Test.SharedSpec (sharedSpec)
import Test.SkillRun.Specs (skillRunSpecs)
import Test.Spec (Spec)
import Test.Tier.FastDomain (fastDomainSpec)
import Test.Tier.FastSampled (smallGroup)
import Test.TimingSpec (timingSpec)

-- | Every spec of the fast tier.
fastSpec ∷ Spec Unit
fastSpec = do
  fastDomainSpec
  svgSpec
  svgCurveSpec
  base64Spec
  validateSpec
  smallGroup validateProperties
  validateCompoundsSpec
  validateNamesSpec
  notationSpec
  notationPhrasesSpec
  notationNamesSpec
  notationAppositivesSpec
  smallGroup notationProperties
  notationCoordinatedSpec
  metricsSpec
  layoutStyleSpec
  layoutGeometrySpec
  layoutSlopeBoundariesSpec
  layoutSlopePolygonsSpec
  smallGroup slopeTextProperties
  overlapSpec
  drawingChecksSpec
  drawingChecksCurvesSpec
  drawingChecksDescendersSpec
  layoutSpec
  layoutRulesSpec
  layoutCompositionSpec
  layoutPropertiesSpec
  fontSpec
  jsonSpec
  analysisSpec
  analysisNamesSpec
  analysisAppositivesSpec
  analysisCompoundAppositivesSpec
  gallerySpec
  metricsDecodingSpec
  descendersDecodingSpec
  embeddingDecodingSpec
  commandSpec
  embedFontSpec
  cliSpec
  conlluSpecs
  filesSpec
  styleRelationsSpec
  layoutMeasureSpec
  layoutOnTheLineSpec
  layoutMarksSpec
  printInkSpec
  previewsSpec
  layoutSettingsSpec
  layoutLegsSpec
  layoutLegRolesSpec
  smallGroup layoutLegsGenerated
  layoutPhrasesSpec
  layoutJunctionsSpec
  layoutPhrasePackingSpec
  layoutPhraseAdverbsSpec
  layoutPhraseInsetSpec
  layoutPhrasePrintSpec
  layoutPrintObjectsSpec
  layoutPhraseOffsetSpec
  layoutPhraseWidenedSpec
  layoutPhraseUnplaceableSpec
  layoutPhraseTimingSpec
  smallGroup layoutPhrasesGenerated
  smallGroup layoutNamesGenerated
  layoutForksSpec
  layoutForkStackingSpec
  smallGroup layoutForksGenerated
  layoutForkDescendersSpec
  layoutForkMarginsSpec
  layoutForkChainSpec
  layoutForkSpacingSpec
  layoutForkWorkedSpec
  layoutForkLinkSpec
  layoutJunctionFloorSpec
  layoutObjectCacheSpec
  layoutCoordinatedSpacingSpec
  layoutCoordinatedSpec
  layoutCoordinatedCrossingsSpec
  layoutCoordinatedDepthSpec
  layoutCoordinatedScanSpec
  layoutCoordinatedNestedSpec
  layoutCoordinatedCountSpec
  layoutRemeasuredSpec
  layoutDescendersSpec
  layoutDescendersLineSpec
  layoutDescendersBoundsSpec
  smallGroup layoutDescendersGenerated
  layoutAppositivesSpec
  layoutAppositiveParenthesesSpec
  layoutAppositivePlacesSpec
  layoutAppositiveCountsSpec
  layoutAppositiveMeasuredSpec
  layoutNamesDrawnSpec
  layoutParenthesesSpec
  layoutCompoundAppositivesSpec
  layoutCompoundAppositivePlacesSpec
  layoutClosingParenthesisSpec
  layoutSlotFragmentSpec
  smallGroup layoutAppositivesGenerated
  corpusSpec
  corpusPlainSpec
  complementSpecs
  connectorSpecs
  diagramLabelsSpec
  timingSpec
  sharedSpec
  skillRunSpecs
