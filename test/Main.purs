module Test.Main (main) where

import Prelude

import Effect (Effect)
import Test.Cli (cliSpec)
import Test.Program.Command (commandSpec)
import Test.Program.EmbedFont (embedFontSpec)
import Test.Domain.Arithmetic (arithmeticSpec)
import Test.Domain.Coordination (coordinationSpec)
import Test.Domain.Extent (extentSpec)
import Test.Domain.ExtentStacking (extentStackingSpec)
import Test.Domain.Font (fontSpec)
import Test.Domain.Geometry (geometrySpec)
import Test.Domain.Primitive (primitiveSpec)
import Test.Domain.TextMetrics (textMetricsSpec)
import Test.Features.Layout (layoutSpec)
import Test.Features.LayoutComposition (layoutCompositionSpec)
import Test.Features.LayoutForkChain (layoutForkChainSpec)
import Test.Features.LayoutForkDescenders (layoutForkDescendersSpec)
import Test.Features.LayoutForkLink (layoutForkLinkSpec)
import Test.Features.LayoutForkMargins (layoutForkMarginsSpec)
import Test.Features.LayoutForkSpacing (layoutForkSpacingSpec)
import Test.Features.LayoutForkWorked (layoutForkWorkedSpec)
import Test.Features.LayoutForks (layoutForksSpec)
import Test.Features.LayoutForkStacking (layoutForkStackingSpec)
import Test.Features.LayoutForksGenerated (layoutForksGeneratedSpec)
import Test.Features.LayoutGeometry (layoutGeometrySpec)
import Test.Features.LayoutJunctionFloor (layoutJunctionFloorSpec)
import Test.Features.LayoutJunctions (layoutJunctionsSpec)
import Test.Features.LayoutLegRoles (layoutLegRolesSpec)
import Test.Features.LayoutLegs (layoutLegsSpec)
import Test.Features.LayoutLegsGenerated (layoutLegsGeneratedSpec)
import Test.Features.LayoutMeasure (layoutMeasureSpec)
import Test.Features.LayoutOnTheLine (layoutOnTheLineSpec)
import Test.Features.LayoutPhraseAdverbs (layoutPhraseAdverbsSpec)
import Test.Features.LayoutPhraseInset (layoutPhraseInsetSpec)
import Test.Features.LayoutPhraseOffset (layoutPhraseOffsetSpec)
import Test.Features.LayoutPhraseTiming (layoutPhraseTimingSpec)
import Test.Features.LayoutPhraseUnplaceable (layoutPhraseUnplaceableSpec)
import Test.Features.LayoutPhraseWidened (layoutPhraseWidenedSpec)
import Test.Features.LayoutPhrasePacking (layoutPhrasePackingSpec)
import Test.Features.LayoutPhrases (layoutPhrasesSpec)
import Test.Features.LayoutPhrasesGenerated (layoutPhrasesGeneratedSpec)
import Test.Features.LayoutProperties (layoutPropertiesSpec)
import Test.Features.LayoutRules (layoutRulesSpec)
import Test.Features.LayoutSettings (layoutSettingsSpec)
import Test.Features.LayoutStyle (layoutStyleSpec)
import Test.Features.Notation (notationSpec)
import Test.Features.NotationPhrases (notationPhrasesSpec)
import Test.Features.NotationProperties (notationPropertiesSpec)
import Test.Features.Validate (validateSpec)
import Test.Features.ValidateCompounds (validateCompoundsSpec)
import Test.Features.ValidateProperties (validatePropertiesSpec)
import Test.Features.StyleRelations (styleRelationsSpec)
import Test.Format.Analysis (analysisSpec)
import Test.Format.Base64 (base64Spec)
import Test.Format.Embedding (embeddingDecodingSpec)
import Test.Format.Gallery (gallerySpec)
import Test.Format.Json (jsonSpec)
import Test.Format.Metrics (metricsDecodingSpec)
import Test.Format.Svg (svgSpec)
import Test.Corpus (corpusSpec)
import Test.CorpusPlain (corpusPlainSpec)
import Test.Domain.DiagramLabels (diagramLabelsSpec)
import Test.DrawingChecksSpec (drawingChecksSpec)
import Test.MetricsSpec (metricsSpec)
import Test.OverlapSpec (overlapSpec)
import Test.Previews (previewsSpec)
import Test.Runtime.Files (filesSpec)
import Test.Spec.Reporter (consoleReporter)
import Test.Spec.Runner.Node (runSpecAndExitProcess)

-- | Runs every spec.
main ∷ Effect Unit
main = runSpecAndExitProcess [ consoleReporter ] do
  geometrySpec
  arithmeticSpec
  primitiveSpec
  extentSpec
  coordinationSpec
  extentStackingSpec
  textMetricsSpec
  svgSpec
  base64Spec
  validateSpec
  validatePropertiesSpec
  validateCompoundsSpec
  notationSpec
  notationPhrasesSpec
  notationPropertiesSpec
  metricsSpec
  layoutStyleSpec
  layoutGeometrySpec
  overlapSpec
  drawingChecksSpec
  layoutSpec
  layoutRulesSpec
  layoutCompositionSpec
  layoutPropertiesSpec
  fontSpec
  jsonSpec
  analysisSpec
  gallerySpec
  metricsDecodingSpec
  embeddingDecodingSpec
  commandSpec
  embedFontSpec
  cliSpec
  filesSpec
  styleRelationsSpec
  layoutMeasureSpec
  layoutOnTheLineSpec
  previewsSpec
  layoutSettingsSpec
  layoutLegsSpec
  layoutLegRolesSpec
  layoutLegsGeneratedSpec
  layoutPhrasesSpec
  layoutJunctionsSpec
  layoutPhrasePackingSpec
  layoutPhraseAdverbsSpec
  layoutPhraseInsetSpec
  layoutPhraseOffsetSpec
  layoutPhraseWidenedSpec
  layoutPhraseUnplaceableSpec
  layoutPhraseTimingSpec
  layoutPhrasesGeneratedSpec
  layoutForksSpec
  layoutForkStackingSpec
  layoutForksGeneratedSpec
  layoutForkDescendersSpec
  layoutForkMarginsSpec
  layoutForkChainSpec
  layoutForkSpacingSpec
  layoutForkWorkedSpec
  layoutForkLinkSpec
  layoutJunctionFloorSpec
  corpusSpec
  corpusPlainSpec
  diagramLabelsSpec
