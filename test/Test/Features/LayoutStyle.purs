module Test.Features.LayoutStyle (layoutStyleSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), either, note)
import Data.Variant (Variant, inj)
import Domain.Diagram (Role(..))
import Domain.Geometry (Offset(..), fromInt, offsetBetween)
import Domain.Primitive (Drawing, strokePattern, strokeWidth)
import Domain.TextMetrics (TextMetrics, mkLength)
import Features.Layout.Style
  ( Settings
  , Style
  , StyleErrors
  , StyleFailure(..)
  , mkStyle
  , settingsOf
  , strokeFor
  )
import Test.Deferred (deferred)
import Test.LayoutDiagrams (clause, isSlanted, segmentsOf, slotOf)
import Test.LayoutFixtures (fixtureSettings, laidOut)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

-- | What a valid style reports for each role: width and pattern.
type StrokeSummary = Either (Variant (StyleErrors ())) (Array String)

layoutStyleSpec ∷ Spec Unit
layoutStyleSpec = describe "Features.Layout.Style" do
  it "accepts the reference settings and keeps them" $ deferred \_ → do
    (settingsOf <$> checked fixtureSettings)
      `shouldEqual` Right fixtureSettings
  it "maps the reference roles to heavy, light and dotted light strokes"
    $ deferred \_ → do
        strokeSummary fixtureSettings `shouldEqual` Right
          [ "(Units 150) Solid", "(Units 75) Solid", "(Units 75) Dotted" ]
  it "refuses a font size or band height of zero or less" $ deferred \_ → do
    strokeSummary (fixtureSettings { fontSize = fromInt 0 })
      `shouldEqual` refused (NotPositive "fontSize") []
    strokeSummary (fixtureSettings { bandHeight = fromInt 0 })
      `shouldEqual` refused (NotPositive "bandHeight") []
    strokeSummary (fixtureSettings { bandHeight = fromInt (-1) })
      `shouldEqual` refused (NotPositive "bandHeight") []
    accepted (fixtureSettings { bandHeight = fromInt 1 })
      `shouldEqual` true
  it "refuses a divider height of zero, and accepts one that shows"
    $ deferred \_ → do
        -- A zero rise or drop draws no crossing; a zero object rise, no
        -- divider at all. Neither shows beyond a line of any role (T04
        -- ruling 3, b), which 225 does at the widest, 150.
        strokeSummary (fixtureSettings { subjectDividerRise = zero })
          `shouldEqual` hidden "subjectDividerRise"
        strokeSummary (fixtureSettings { subjectDividerDrop = zero })
          `shouldEqual` hidden "subjectDividerDrop"
        -- The complement divider rises the object rise rounded down to
        -- the 4-unit lattice, so it shows from 228 (correction 2, F1).
        strokeSummary (fixtureSettings { objectDividerRise = zero })
          `shouldEqual` hiddenWithComplement
        accepted
          ( fixtureSettings
              { subjectDividerRise = fromInt 225
              , subjectDividerDrop = fromInt 225
              , objectDividerRise = fromInt 228
              }
          )
          `shouldEqual` true
  it "refuses a line of width zero" $ deferred \_ → do
    strokeSummary
      ( fixtureSettings
          { lines { secondary { width = fromInt 0 } } }
      )
      `shouldEqual` refused (NotPositive "secondary") []
  it "refuses a negative length and accepts zero" $ deferred \_ → do
    strokeSummary (fixtureSettings { slotGap = fromInt (-1) })
      `shouldEqual` refused (Negative "slotGap") []
    accepted (fixtureSettings { slotGap = zero }) `shouldEqual` true
  it "hangs a word of no advance down and to the right" $ deferred \_ → do
    -- Round 4, F5, the zero case: span 1760 + 0 + 400 = 2160, so
    -- k = 432 and the slant is (3 × 432, 4 × 432) = (1296, 1728).
    map slantOffsets (zeroAdvanceDrawing "dog" [ "The" ] "barks")
      `shouldEqual` Right [ Offset { x: fromInt 1296, y: fromInt 1728 } ]
  it "keeps a letter's body off its line: 2 × textGap > Primary width"
    $ deferred \_ → do
        -- T04b ruling 4. At width 150, a gap of 75 puts the baseline on
        -- the stroke's edge, touching it; 76 clears it by a unit.
        strokeSummary (fixtureSettings { textGap = fromInt 75 })
          `shouldEqual` refused (Unmet (textRelation "primary")) []
        accepted (fixtureSettings { textGap = fromInt 76 })
          `shouldEqual` true
  it "keeps a slant's word off the line it hangs from: 2 × hangGap > width"
    $ deferred \_ → do
        strokeSummary (fixtureSettings { hangGap = fromInt 75 })
          `shouldEqual` refused (Unmet (hangRelation "primary")) []
        accepted (fixtureSettings { hangGap = fromInt 76 })
          `shouldEqual` true
  it "decides a light width of 75 on doubled units: 37 refused, 38 accepted"
    $ deferred \_ → do
        -- 2 × 37 = 74 < 75 and 2 × 38 = 76 > 75: half of 75 is never
        -- rounded. Every role is 75 wide here, so each is named.
        strokeSummary (allLight { textGap = fromInt 37 })
          `shouldEqual` refused (Unmet (textRelation "primary"))
            (map (Unmet <<< textRelation) [ "secondary", "connector" ])
        accepted (allLight { textGap = fromInt 38 }) `shouldEqual` true
        strokeSummary (allLight { hangGap = fromInt 37 })
          `shouldEqual` refused (Unmet (hangRelation "primary"))
            (map (Unmet <<< hangRelation) [ "secondary", "connector" ])
        accepted (allLight { hangGap = fromInt 38 }) `shouldEqual` true
  it "holds for a Secondary or Connector line wider than the Primary"
    $ deferred \_ → do
        -- A diagram may draw any line in any role (T03 round 3, F2).
        strokeSummary (withSecondary 800)
          `shouldEqual` refused (Unmet (textRelation "secondary"))
            [ Unmet (hangRelation "secondary") ]
        accepted (withSecondary 799) `shouldEqual` true
        strokeSummary (withConnector 800)
          `shouldEqual` refused (Unmet (textRelation "connector"))
            [ Unmet (hangRelation "connector") ]
        accepted (withConnector 799) `shouldEqual` true
  it "reports every failure, in order" $ deferred \_ → do
    strokeSummary
      ( fixtureSettings
          { fontSize = fromInt (-1)
          , textGap = fromInt (-1)
          , hangGap = fromInt (-1)
          , margin = fromInt (-1)
          , lines { primary { width = fromInt 0 } }
          }
      )
      `shouldEqual` refused (NotPositive "fontSize")
        [ Negative "textGap"
        , Negative "hangGap"
        , Negative "margin"
        , NotPositive "primary"
        , Unmet (textRelation "primary")
        , Unmet (textRelation "secondary")
        , Unmet (textRelation "connector")
        , Unmet (hangRelation "primary")
        , Unmet (hangRelation "secondary")
        , Unmet (hangRelation "connector")
        ]
  where
  zero = fromInt 0
  withSecondary width = fixtureSettings
    { lines { secondary { width = fromInt width } } }
  withConnector width = fixtureSettings
    { lines { connector { width = fromInt width } } }
  allLight = fixtureSettings { lines { primary { width = fromInt 75 } } }
  textRelation role = "textGap > " <> role <> " width / 2"
  hangRelation role = "hangGap > " <> role <> " width / 2"
  hidden field = refused (NotPositive field) (unseen field)
  hiddenWithComplement = refused (NotPositive "objectDividerRise")
    ( unseen "objectDividerRise"
        <> unseen "objectDividerRise rounded down to 4"
    )
  unseen field =
    map (Unmet <<< shownBeyond field) [ "primary", "secondary", "connector" ]
  shownBeyond field role =
    field <> " ≥ " <> role <> " width / 2 + " <> role <> " width"

checked ∷ Settings → Either (Variant (StyleErrors ())) Style
checked settings = mkStyle referenceMetrics settings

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
  style ← lmap show
    (checkedWith (referenceMetrics { advance = const (Right length) }))
  laidOut style diagram
  where
  diagram = clause (slotOf subject modifiers) (slotOf verb []) []

checkedWith ∷ TextMetrics → Either (Variant (StyleErrors ())) Style
checkedWith metrics = mkStyle metrics fixtureSettings

-- | Each slant's displacement from its attachment point.
slantOffsets ∷ Drawing → Array Offset
slantOffsets drawing = map offsetOf
  (Array.filter isSlanted (segmentsOf drawing))
  where
  offsetOf segment = offsetBetween segment.from segment.to

refused ∷ StyleFailure → Array StyleFailure → StrokeSummary
refused first rest = Left
  (inj (Proxy ∷ Proxy "invalidStyle") (NonEmptyArray.cons' first rest))
