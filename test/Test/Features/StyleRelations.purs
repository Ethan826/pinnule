-- | T04 ruling 3, a drawable style: (b) a divider shows at least one full
-- | stroke width beyond the edge of the baseline it crosses or rises from,
-- | for a baseline of any role; (c) a baseline has positive length
-- | whatever its words measure. Each relation is tested at its boundary:
-- | the last value accepted and the first refused. Ruling 5: a drawing
-- | names the configured font first, then T03's serif stack.
module Test.Features.StyleRelations (styleRelationsSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Variant (Variant, inj)
import Domain.Diagram (Diagram(..), Part(..), Role(..))
import Domain.Geometry (Offset(..), Units, fromInt, offsetBetween)
import Domain.Primitive (Primitive(..))
import Domain.TextMetrics (noLength)
import Features.Layout.Style
  ( Settings
  , Style
  , StyleErrors
  , StyleFailure(..)
  , fontFamilyFor
  , mkStyle
  )
import Test.Deferred (deferred)
import Test.LayoutDiagrams (slotOf)
import Test.LayoutFixtures (fixtureSettings, laidOut)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

type Verdict = Either (Variant (StyleErrors ())) Unit

styleRelationsSpec ∷ Spec Unit
styleRelationsSpec = describe "Features.Layout.Style, a drawable style" do
  it "shows a subject divider's rise beyond a Primary baseline"
    $ deferred \_ → do
        -- 2 × 225 = 450 = 150 + 2 × 150: half the width hides in the line,
        -- one full width shows.
        verdict (wide { subjectDividerRise = fromInt 225 })
          `shouldEqual` Right unit
        verdict (wide { subjectDividerRise = fromInt 224 })
          `shouldEqual` unmet ("subjectDividerRise" `beyond` "primary") []
  it "shows a subject divider's drop beyond a Primary baseline"
    $ deferred \_ → do
        verdict (wide { subjectDividerDrop = fromInt 225 })
          `shouldEqual` Right unit
        verdict (wide { subjectDividerDrop = fromInt 224 })
          `shouldEqual` unmet ("subjectDividerDrop" `beyond` "primary") []
  it "shows an object divider's rise beyond a Primary baseline"
    $ deferred \_ → do
        verdict (wide { objectDividerRise = fromInt 225 })
          `shouldEqual` Right unit
        verdict (wide { objectDividerRise = fromInt 224 })
          `shouldEqual` unmet ("objectDividerRise" `beyond` "primary") []
  it "rounds nothing for an odd width: 2 × 227 ≥ 3 × 151 > 2 × 226"
    $ deferred \_ → do
        verdict (oddPrimary { objectDividerRise = fromInt 227 })
          `shouldEqual` Right unit
        verdict (oddPrimary { objectDividerRise = fromInt 226 })
          `shouldEqual` unmet ("objectDividerRise" `beyond` "primary") []
  it "holds for a baseline of the Secondary role" $ deferred \_ → do
    -- A Secondary line of width 200 needs 300.
    verdict (allDividers 300 (withSecondary 200)) `shouldEqual` Right unit
    verdict (allDividers 299 (withSecondary 200)) `shouldEqual` unmet
      ("subjectDividerRise" `beyond` "secondary")
      [ "subjectDividerDrop" `beyond` "secondary"
      , "objectDividerRise" `beyond` "secondary"
      ]
  it "holds for a baseline of the Connector role" $ deferred \_ → do
    verdict (allDividers 300 (withConnector 200)) `shouldEqual` Right unit
    verdict (allDividers 299 (withConnector 200)) `shouldEqual` unmet
      ("subjectDividerRise" `beyond` "connector")
      [ "subjectDividerDrop" `beyond` "connector"
      , "objectDividerRise" `beyond` "connector"
      ]
  it "refuses a word padding of zero and accepts one" $ deferred \_ → do
    verdict (fixtureSettings { wordPadding = fromInt 1 })
      `shouldEqual` Right unit
    verdict (fixtureSettings { wordPadding = fromInt 0 })
      `shouldEqual` refused (NotPositive "wordPadding") []
  it "draws a baseline of positive length when no word has an advance"
    $ deferred \_ → do
        -- One slot, no slants: padding, no advance, padding, so 1 + 0 + 1.
        map baselineLengths
          (zeroAdvanceDrawing (fixtureSettings { wordPadding = fromInt 1 }))
          `shouldEqual` Right [ fromInt 2 ]
  it "names the configured font first, then the serif stack" $ deferred \_ → do
    fontFamilyFor "EB Garamond" `shouldEqual` ("\"EB Garamond\", " <> stack)
  it "escapes a quotation mark and a backslash in the family" $ deferred \_ → do
    fontFamilyFor "A\"B\\C" `shouldEqual` ("\"A\\\"B\\\\C\", " <> stack)
  where
  wide = fixtureSettings { textGap = fromInt 1000 }
  oddPrimary = wide { lines { primary { width = fromInt 151 } } }
  withSecondary width = wide { lines { secondary { width = fromInt width } } }
  withConnector width = wide { lines { connector { width = fromInt width } } }
  beyond field role =
    field <> " ≥ " <> role <> " width / 2 + " <> role <> " width"
  stack = "\"Iowan Old Style\", \"Palatino Linotype\", Palatino, "
    <> "\"Book Antiqua\", Georgia, serif"

allDividers ∷ Int → Settings → Settings
allDividers height settings = settings
  { subjectDividerRise = fromInt height
  , subjectDividerDrop = fromInt height
  , objectDividerRise = fromInt height
  }

verdict ∷ Settings → Verdict
verdict settings = map (const unit) (mkStyle referenceMetrics settings)

unmet ∷ String → Array String → Verdict
unmet first rest = refused (Unmet first) (map Unmet rest)

refused ∷ StyleFailure → Array StyleFailure → Verdict
refused first rest = Left
  (inj (Proxy ∷ Proxy "invalidStyle") (NonEmptyArray.cons' first rest))

-- | A clause of the one slot "Love", with every string advancing zero
-- | units.
zeroAdvanceDrawing ∷ Settings → Either String (Array Primitive)
zeroAdvanceDrawing settings = do
  style ← lmap show checked
  drawing ← laidOut style diagram
  pure drawing.primitives
  where
  metrics = referenceMetrics { advance = const (Right noLength) }
  checked = mkStyle metrics settings ∷ Either (Variant (StyleErrors ())) Style
  diagram = ClauseDiagram
    { role: Primary, first: Plain (slotOf "Love" []), rest: [] }

-- | The horizontal length of the first segment, the baseline.
baselineLengths ∷ Array Primitive → Array Units
baselineLengths primitives = Array.take 1 (Array.mapMaybe lengthOf primitives)
  where
  lengthOf primitive = case primitive of
    SegmentPrimitive segment → Just (lengthAlong segment.from segment.to)
    CornerPrimitive _ → Nothing
    LabelPrimitive _ → Nothing
    CurvePrimitive _ → Nothing
  lengthAlong from to = xOf (offsetBetween from to)
  xOf (Offset offset) = offset.x
