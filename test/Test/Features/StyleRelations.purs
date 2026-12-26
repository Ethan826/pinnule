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
  ( MarkLength(..)
  , Settings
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
        verdict (wide { subjectDividerRise = height 150 }) `shouldEqual` Right
          unit
        verdict (wide { subjectDividerRise = height 149 })
          `shouldEqual` unmet ("subjectDividerRise" `beyond` "primary") []
  it "shows a subject divider's drop beyond a Primary baseline"
    $ deferred \_ → do
        verdict (wide { subjectDividerDrop = height 150 }) `shouldEqual` Right
          unit
        verdict (wide { subjectDividerDrop = height 149 })
          `shouldEqual` unmet ("subjectDividerDrop" `beyond` "primary") []
  it "shows an object divider's rise beyond a Primary baseline"
    $ deferred \_ → do
        verdict (wide { objectDividerRise = height 150 }) `shouldEqual` Right
          unit
        verdict (wide { objectDividerRise = height 149 })
          `shouldEqual` unmet ("objectDividerRise" `beyond` "primary") []
  it "measures the visible rise from an odd-width edge" $ deferred \_ → do
    verdict (oddPrimary { objectDividerRise = height 151 }) `shouldEqual` Right
      unit
    verdict (oddPrimary { objectDividerRise = height 150 })
      `shouldEqual` unmet ("objectDividerRise" `beyond` "primary") []
  it "refuses a tick that rounds to no rise on a hairline" $ deferred \_ → do
    -- The rounded edge is 1. At 26 + 1 the nearest step is zero;
    -- at 27 + 1 it is 55.
    verdict (hairlines { complementDividerRise = height 27 }) `shouldEqual`
      Right unit
    verdict (hairlines { complementDividerRise = height 26 })
      `shouldEqual` unmet (complementRise `beyond` "primary")
        [ complementRise `beyond` "secondary"
        , complementRise `beyond` "connector"
        ]
  it "checks the complement tick after rounding" $ deferred \_ → do
    -- At the half-width of 75, 173 gives 248, which rounds to 275 and
    -- shows 200. At 172 + 75 = 247, the tick rounds to 220 and shows 145.
    verdict (wide { complementDividerRise = height 173 }) `shouldEqual` Right
      unit
    verdict (wide { complementDividerRise = height 172 })
      `shouldEqual` unmet (complementRise `beyond` "primary") []
  it "holds for a baseline of the Secondary role" $ deferred \_ → do
    verdict (allDividers 200 (withSecondary 200)) `shouldEqual` Right unit
    verdict (allDividers 199 (withSecondary 200)) `shouldEqual` unmet
      ("subjectDividerRise" `beyond` "secondary")
      [ "subjectDividerDrop" `beyond` "secondary"
      , "objectDividerRise" `beyond` "secondary"
      ]
  it "holds for a baseline of the Connector role" $ deferred \_ → do
    verdict (allDividers 200 (withConnector 200)) `shouldEqual` Right unit
    verdict (allDividers 199 (withConnector 200)) `shouldEqual` unmet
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
        -- One slot, no slants: half a tall letter on either side of
        -- zero advance, so 560 + 0 + 560 (G2d ruling 1).
        map baselineLengths
          (zeroAdvanceDrawing (fixtureSettings { wordPadding = fromInt 1 }))
          `shouldEqual` Right [ fromInt 1120 ]
  it "names the configured font first, then the serif stack" $ deferred \_ → do
    fontFamilyFor "EB Garamond" `shouldEqual` ("\"EB Garamond\", " <> stack)
  it "escapes a quotation mark and a backslash in the family" $ deferred \_ → do
    fontFamilyFor "A\"B\\C" `shouldEqual` ("\"A\\\"B\\\\C\", " <> stack)
  where
  wide = fixtureSettings { textGap = fromInt 1000 }
  oddPrimary = wide { lines { primary { width = fromInt 151 } } }
  withSecondary width = wide { lines { secondary { width = fromInt width } } }
  withConnector width = wide { lines { connector { width = fromInt width } } }
  hairlines = wide
    { lines
        { primary { width = fromInt 1 }
        , secondary { width = fromInt 1 }
        , connector { width = fromInt 1 }
        }
    }
  height = FixedLength <<< fromInt
  complementRise = "complementDividerRise"
  beyond field role =
    field <> " ≥ " <> role <> " width"
  stack = "\"Iowan Old Style\", \"Palatino Linotype\", Palatino, "
    <> "\"Book Antiqua\", Georgia, serif"

allDividers ∷ Int → Settings → Settings
allDividers height settings = settings
  { subjectDividerRise = FixedLength (fromInt height)
  , subjectDividerDrop = FixedLength (fromInt height)
  , objectDividerRise = FixedLength (fromInt height)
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
    PolylinePrimitive _ → Nothing
    LabelPrimitive _ → Nothing
    CurvePrimitive _ → Nothing
  lengthAlong from to = xOf (offsetBetween from to)
  xOf (Offset offset) = offset.x
