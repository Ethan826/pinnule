-- | Modifiers of modifiers (notation reference 2.7, P2-T02 rulings 3 to
-- | 5, owner ruling R1). A dependent hangs on a slant parallel to its
-- | principal's, on the principal's lower left, from a level leg that
-- | leaves the principal partway down and runs left. Worked with the
-- | fixed metric and the reference settings at 1600: text gap 175, hang
-- | gap 675, extension 400, ascent 1280, descent 320, 960 a code point,
-- | a light stroke of 75, and an em / 16 of 100.
-- |
-- | - A slant's word starts 387 steps along it, at (1301, 1443) from its
-- |   attachment: 20 × 387 ≥ 5 × 675 + 3 × (175 + 1280) = 7740.
-- | - The leg is 2125 long (R1): the slants lie 4 L / 5 apart, at least
-- |   175 + 1280 + max(75 / 2, 320 - 175) + 100 = 1700, so
-- |   8 L ≥ 10 × (175 + 1280 + 100) + max(5 × 75, 10 × 145) = 17000.
-- | - It leaves 179 steps down the principal, at (537, 716): its top,
-- |   716 - 37.5, lies max(675, 320 - 175 + 100) = 675 below the line,
-- |   8 t ≥ 2 × 675 + 75.
-- | - "quietly" runs 1935 + 6720 + 400 = 9055, 1811 steps: (5433, 7244).
-- | - The leg ends at (537 - 2125, 716) = (-1588, 716), where "very"'s
-- |   slant attaches; "very" starts 387 steps along it, as every slant's
-- |   word does, at (-287, 2159); its slant runs 1935 + 3840 + 400 =
-- |   6175, 1235 steps: (2117, 5656).
module Test.Features.LayoutLegs (layoutLegsSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import Domain.Diagram
  ( Branch(..)
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Role(..)
  )
import Domain.Extent (fit)
import Domain.Fragment (shift)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , displace
  , fromInt
  , negateUnits
  , toBigInt
  )
import Domain.Primitive
  ( Drawing
  , Primitive(..)
  , Segment
  , strokeWidth
  , threeFour
  )
import Effect.Aff (Aff)
import Features.Layout.Branch (branchFragment)
import Features.Layout.Leg (legLength)
import Features.Layout.Slant (attachmentSpacing)
import Features.Layout.Style (Settings, Style, settingsAt, sixteenthOfEm)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.CorpusAnalyses (stillMoreRapidly, veryQuietly)
import Test.Deferred (deferred)
import Test.DrawingChecks (clearanceFaults)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutFixtures
  ( Strokes
  , checkedStyle
  , drawn
  , drawnDiagram
  , withStrokes
  )
import Test.LayoutLegChecks
  ( attachmentsOf
  , hangsByLeg
  , labelNamed
  , levelLegs
  , ownSlant
  )
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutLegsSpec ∷ Spec Unit
layoutLegsSpec = describe "Features.Layout, modifiers of modifiers" do
  it "draws very on a parallel slant lower left of quietly, by one leg"
    $ deferred \_ →
        case drawn (referenceSettings unit) veryQuietly, withStrokes identity of
          Right [ drawing ], Right strokes → do
            map (present drawing) (veryQuietlyWorked strokes drawing)
              `shouldEqual` [ true, true, true, true ]
            Array.length (levelLegs drawing) `shouldEqual` 1
          outcome, _ → unexpected outcome
  it "makes the leg 2125, the least that meets R1's margin" $ deferred \_ → do
    map (flip legLength Secondary) (checkedStyle (referenceSettings unit))
      `shouldEqual` Right (fromInt 2125)
    -- very's box lies 4 L / 5 - (175 + 1280) = 1700 - 1455 = 245 from
    -- quietly's centre line; the farther of the stroke's edge, 37.5, and
    -- quietly's descenders, 320 - 175 = 145, lies 145 from it: 100
    -- clear, an em / 16. One unit less moves very 4/5 nearer: 99.2,
    -- short of 100. In tenths, 1000 and 992 against 1000.
    map (map veryClearances) (drawn (referenceSettings unit) veryQuietly)
      `shouldEqual` Right [ Just (map BigInt.fromInt [ 1000, 992 ]) ]
  it "hangs still from more and more from rapidly, each by its own leg"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \metrics style →
          case drawnAll style stillMoreRapidly of
            Right [ drawing ] → do
              [ hangs drawing "more" "rapidly", hangs drawing "still" "more" ]
                `shouldEqual` [ true, true ]
              Array.length (levelLegs drawing) `shouldEqual` 2
              clearanceFaults metrics (garamondSettings unit).textGap drawing
                `shouldEqual` []
            outcome → unexpected outcome
  it "fits a slant with a dependent after a plain slant, clear of it"
    $ deferred \_ →
        packed [ plain "A", principal "enjoyable" [ plain "highly" ] ]
          `shouldEqual` Right fittedClear
  it "fits a plain slant after a slant with a dependent, clear of it"
    $ deferred \_ →
        packed [ principal "quietly" [ plain "very" ], plain "now" ]
          `shouldEqual` Right fittedClear
  where
  hangs drawing dependent principalWord =
    hangsByLeg (garamondSettings unit).textGap drawing dependent principalWord
  plain word = Slant { role: Secondary, word, dependents: [] }
  principal word dependents = Slant { role: Secondary, word, dependents }
  fittedClear = { faults: [], fitted: true, widened: true }

referenceSettings ∷ Unit → Settings
referenceSettings _ = settingsAt (fromInt 1600)

-- | Fails, showing the primitives drawn, or why nothing was.
unexpected ∷ Either String (Array Drawing) → Aff Unit
unexpected outcome = fail (show (map (map _.primitives) outcome))

present ∷ Drawing → Primitive → Boolean
present drawing primitive = Array.elem primitive drawing.primitives

-- | The worked primitives, placed from where "quietly"'s word starts:
-- | its slant attaches (1301, 1443) before that.
veryQuietlyWorked ∷ Strokes → Drawing → Array Primitive
veryQuietlyWorked { light } drawing = maybe [] worked
  (_.start <$> labelNamed "quietly" drawing)
  where
  worked quietly =
    [ segment (from quietly 0 0) (from quietly 5433 7244)
    , segment (from quietly 537 716) (from quietly (-1588) 716)
    , segment (from quietly (-1588) 716) (from quietly 2117 5656)
    , LabelPrimitive
        { text: "very"
        , start: from quietly (-287) 2159
        , fontSize: fromInt 1600
        , direction: threeFour
        }
    ]
  segment start end = SegmentPrimitive { from: start, to: end, stroke: light }
  from quietly x y = displace quietly
    (Offset { x: fromInt (x - 1301), y: fromInt (y - 1443) })

-- | In tenths, how far "very"'s text box lies, at right angles to both
-- | slants, beyond the farther of the edge of "quietly"'s stroke and the
-- | reach of "quietly"'s descenders past its slant (R1), with the leg as
-- | drawn and with it one unit shorter, which moves "very" 4/5 of a unit
-- | nearer. The box's near side lies the ascent, 1280, off its baseline,
-- | whose distance from the principal's centre line is the start's
-- | offset along (-4, 3) / 5: 10 × that is 2 (-4 dx + 3 dy). The
-- | descenders reach the descent, 320, less the text gap, 175, past it.
veryClearances ∷ Drawing → Maybe (Array BigInt)
veryClearances drawing = do
  quietly ← labelNamed "quietly" drawing
  very ← labelNamed "very" drawing
  slant ← ownSlant (referenceSettings unit).textGap drawing quietly
  pure [ clearanceOf slant very.start, clearanceOf slant very.start - eight ]
  where
  eight = BigInt.fromInt 8

clearanceOf ∷ Segment → Point → BigInt
clearanceOf slant (Point start) = baseline - ascent - max halfWidth reach
  where
  Point from = slant.from
  dx = toBigInt start.x - toBigInt from.x
  dy = toBigInt start.y - toBigInt from.y
  baseline = BigInt.fromInt 2 * (BigInt.fromInt (-4) * dx + three * dy)
  ascent = BigInt.fromInt 12800
  halfWidth = BigInt.fromInt 5 * toBigInt (strokeWidth slant.stroke)
  reach = BigInt.fromInt 1450
  three = BigInt.fromInt 3

-- | The clearance faults; whether the second slant attaches exactly
-- | where ruling 5 puts it, the larger of `attachmentSpacing` after the
-- | first and Kennedy's fit of its extent after the first's, an em / 16
-- | apart; and whether that is further than `attachmentSpacing`.
type Packing = { faults ∷ Array String, fitted ∷ Boolean, widened ∷ Boolean }

-- | Two slants under a subject, drawn with the fixed metric.
packed ∷ Array Branch → Either String Packing
packed branches = do
  style ← checkedStyle settings
  drawing ← drawnDiagram settings (subjectWith branches)
  required ← requiredGap style branches
  pure (packingOf style required drawing)
  where
  settings = referenceSettings unit

packingOf ∷ Style → Units → Drawing → Packing
packingOf style required drawing =
  { faults: clearanceFaults referenceMetrics textGap drawing
  , fitted: gap == toBigInt required
  , widened: toBigInt required > spacing
  }
  where
  textGap = (referenceSettings unit).textGap
  gap = case attachmentsOf drawing of
    [ first, second ] → second - first
    _ → zero
  spacing = toBigInt (attachmentSpacing style Secondary)

-- | Ruling 5 restated for two slants: the first at the padding, the
-- | second at the larger of the spacing after it and the fit of its
-- | whole extent after the first's; the distance between the two.
requiredGap ∷ Style → Array Branch → Either String Units
requiredGap style branches = case branches of
  [ first, second ] → do
    before ← lmap show (branchFragment style first)
    after ← lmap show (branchFragment style second)
    pure (gapBetween (shift padding before).extent after.extent)
  _ → Left "two slants expected"
  where
  settings = referenceSettings unit
  padding = settings.wordPadding
  spaced = padding <> attachmentSpacing style Secondary
  hair = sixteenthOfEm settings
  gapBetween placed next =
    positionOf (fit hair placed next) <> negateUnits padding
  positionOf fitted = maybe spaced (max spaced) fitted

-- | "entertainment | was" with the slants under the subject.
subjectWith ∷ Array Branch → Diagram
subjectWith branches = ClauseDiagram
  { role: Primary
  , first: Plain { words: NonEmptyArray.singleton "entertainment", branches }
  , rest:
      [ { divider: SubjectPredicate Primary
        , slot: Plain { words: NonEmptyArray.singleton "was", branches: [] }
        }
      ]
  }
