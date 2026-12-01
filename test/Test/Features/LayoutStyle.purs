module Test.Features.LayoutStyle (layoutStyleSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either, note)
import Data.Variant (Variant, inj)
import Domain.Diagram (Role(..))
import Domain.Geometry (Offset(..), Units, fromInt, offsetBetween)
import Domain.Primitive (Drawing, strokePattern, strokeWidth)
import Domain.TextMetrics (TextMetrics, mkLength)
import Features.Layout (layout)
import Features.Layout.Style
  ( Settings
  , Style
  , StyleErrors
  , StyleFailure(..)
  , mkStyle
  , referenceSettings
  , settingsOf
  , strokeFor
  )
import Test.LayoutDiagrams (clause, isSlanted, segmentsOf, slotOf)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

-- | What a valid style reports for each role: width and pattern.
type StrokeSummary = Either (Variant (StyleErrors ())) (Array String)

layoutStyleSpec ∷ Spec Unit
layoutStyleSpec = describe "Features.Layout.Style" do
  it "accepts the reference settings and keeps them" do
    (settingsOf <$> checked referenceSettings)
      `shouldEqual` Right referenceSettings
  it "maps the reference roles to heavy, light and dotted light strokes" do
    strokeSummary referenceSettings `shouldEqual` Right
      [ "(Units 150) Solid", "(Units 75) Solid", "(Units 75) Dotted" ]
  it "holds ruling 7's constants, as R1 and R3 amend them" do
    lengthsOf referenceSettings `shouldEqual`
      map fromInt
        [ 1600, 400, 800, 400, 1400, 1400, 1400, 800, 400, 400, 1000 ]
    referenceSettings.fontFamily `shouldEqual`
      ( "\"Iowan Old Style\", \"Palatino Linotype\", Palatino, "
          <> "\"Book Antiqua\", Georgia, serif"
      )
  it "refuses a font size or band height of zero or less" do
    strokeSummary (referenceSettings { fontSize = fromInt 0 })
      `shouldEqual` refused (NotPositive "fontSize") []
    strokeSummary (referenceSettings { bandHeight = fromInt 0 })
      `shouldEqual` refused (NotPositive "bandHeight") []
    strokeSummary (referenceSettings { bandHeight = fromInt (-1) })
      `shouldEqual` refused (NotPositive "bandHeight") []
    accepted (referenceSettings { bandHeight = fromInt 1 })
      `shouldEqual` true
  it "refuses a divider height of zero and accepts one" do
    -- A zero rise or drop draws no crossing; a zero object rise, no
    -- divider at all.
    strokeSummary (referenceSettings { subjectDividerRise = zero })
      `shouldEqual` refused (NotPositive "subjectDividerRise") []
    strokeSummary (referenceSettings { subjectDividerDrop = zero })
      `shouldEqual` refused (NotPositive "subjectDividerDrop") []
    strokeSummary (referenceSettings { objectDividerRise = zero })
      `shouldEqual` refused (NotPositive "objectDividerRise") []
    accepted
      ( referenceSettings
          { subjectDividerRise = fromInt 1
          , subjectDividerDrop = fromInt 1
          , objectDividerRise = fromInt 1
          }
      )
      `shouldEqual` true
  it "refuses a line of width zero" do
    strokeSummary
      ( referenceSettings
          { lines { secondary { width = fromInt 0 } } }
      )
      `shouldEqual` refused (NotPositive "secondary") []
  it "refuses a negative length and accepts zero" do
    strokeSummary (referenceSettings { slotGap = fromInt (-1) })
      `shouldEqual` refused (Negative "slotGap") []
    accepted (referenceSettings { slotGap = zero }) `shouldEqual` true
  it "hangs a word of no advance down and to the right" do
    -- Round 4, F5, the zero case: span 1760 + 0 + 400 = 2160, so
    -- k = 432 and the slant is (3 × 432, 4 × 432) = (1296, 1728).
    map slantOffsets (zeroAdvanceDrawing "dog" [ "The" ] "barks")
      `shouldEqual` Right [ Offset { x: fromInt 1296, y: fromInt 1728 } ]
  it "keeps words clear of their line: 2 × gap ≥ 2 × descent + Primary" do
    -- 2 × 400 = 800 = 2 × 320 + 160; at 161 the words' box would reach
    -- half a unit into the baseline's stroke.
    accepted (withPrimary 160) `shouldEqual` true
    strokeSummary (withPrimary 161)
      `shouldEqual` refused (Unmet primaryRelation) []
    -- At the reference width 150: 2 × 395 = 790 = 640 + 150.
    accepted (referenceSettings { textGap = fromInt 395 })
      `shouldEqual` true
    strokeSummary (referenceSettings { textGap = fromInt 394 })
      `shouldEqual` refused (Unmet primaryRelation) []
  it "keeps a slant's word clear of its slant, with the same relation" do
    accepted (withSecondary 160) `shouldEqual` true
    strokeSummary (withSecondary 161)
      `shouldEqual` refused (Unmet secondaryRelation) []
  it "keeps a Connector line's word clear of it, with the same relation" do
    -- A diagram may draw any line as a Connector (T03 round 3, F2):
    -- 2 × 400 = 800 = 2 × 320 + 160 is accepted, 161 refused.
    accepted (withConnector 160) `shouldEqual` true
    strokeSummary (withConnector 161)
      `shouldEqual` refused (Unmet connectorRelation) []
  it "reports every failure, in order" do
    strokeSummary
      ( referenceSettings
          { fontSize = fromInt (-1)
          , textGap = fromInt (-1)
          , margin = fromInt (-1)
          , lines { primary { width = fromInt (-150) } }
          }
      )
      `shouldEqual` refused (NotPositive "fontSize")
        [ Negative "textGap"
        , Negative "margin"
        , NotPositive "primary"
        , Unmet primaryRelation
        , Unmet secondaryRelation
        , Unmet connectorRelation
        ]
  where
  zero = fromInt 0
  withPrimary width = referenceSettings
    { lines { primary { width = fromInt width } } }
  withSecondary width = referenceSettings
    { lines { secondary { width = fromInt width } } }
  withConnector width = referenceSettings
    { lines { connector { width = fromInt width } } }
  primaryRelation = "textGap ≥ descent + primary width / 2"
  secondaryRelation = "textGap ≥ descent + secondary width / 2"
  connectorRelation = "textGap ≥ descent + connector width / 2"

checked ∷ Settings → Either (Variant (StyleErrors ())) Style
checked = mkStyle referenceMetrics

accepted ∷ Settings → Boolean
accepted settings = either (const false) (const true) (checked settings)

strokeSummary ∷ Settings → StrokeSummary
strokeSummary = summaryWith referenceMetrics

summaryWith ∷ TextMetrics → Settings → StrokeSummary
summaryWith metrics settings = summaryOf <$> mkStyle metrics settings
  where
  summaryOf style = map (describeStroke <<< strokeFor style)
    [ Primary, Secondary, Connector ]
  describeStroke stroke = show (strokeWidth stroke) <> " "
    <> show (strokePattern stroke)

-- | A two-slot clause drawn with every word advancing zero units.
zeroAdvanceDrawing
  ∷ String → Array String → String → Either String Drawing
zeroAdvanceDrawing subject modifiers verb = do
  length ← note "zero refused as a length" (mkLength (fromInt 0))
  style ← either (Left <<< show) Right
    (checkedWith (referenceMetrics { advance = const length }))
  pure (layout style diagram)
  where
  diagram = clause (slotOf subject modifiers) (slotOf verb []) []

checkedWith ∷ TextMetrics → Either (Variant (StyleErrors ())) Style
checkedWith metrics = mkStyle metrics referenceSettings

-- | Each slant's displacement from its attachment point.
slantOffsets ∷ Drawing → Array Offset
slantOffsets drawing = map offsetOf
  (Array.filter isSlanted (segmentsOf drawing))
  where
  offsetOf segment = offsetBetween segment.from segment.to

lengthsOf ∷ Settings → Array Units
lengthsOf settings =
  [ settings.fontSize
  , settings.textGap
  , settings.slotGap
  , settings.wordPadding
  , settings.subjectDividerRise
  , settings.subjectDividerDrop
  , settings.objectDividerRise
  , settings.attachmentGap
  , settings.slantExtension
  , settings.bandHeight
  , settings.margin
  ]

refused ∷ StyleFailure → Array StyleFailure → StrokeSummary
refused first rest = Left
  (inj (Proxy ∷ Proxy "invalidStyle") (NonEmptyArray.cons' first rest))
