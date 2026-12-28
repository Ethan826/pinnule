-- | Joined modifiers' spacing (G4b steps 1, 2 and 4), worked by hand.
-- |
-- | The fixtures' style: a tall letter of 1120, a descent of 320, a hair
-- | of 100, a heavy line 150 wide, light and dashed strokes 75 wide, text
-- | gaps of 400 on the heavy line and 363 on the others. Under a heavy
-- | line the dashed line stands 75 + 1680 = 1755 down, beyond 75 + 100 +
-- | 1120 + 363 = 1658; labels stand on base 1755 - 363 = 1392, their ink
-- | tops at 272. A slant meets the lattice at or below the line at
-- | ceil(1755 / 56) = 32 steps, and at or below its lower edge, 1793, at
-- | 33. A label with no descender keeps ceil((66 × 1392 + 130 × 100 + 65
-- | × 75) / 112) = 980 from the left slant and ceil((17875 - 66 × 272) /
-- | 112) = 0 from the right.
-- |
-- | A style with an odd tall letter, 1121, and odd strokes, a heavy line
-- | 151 wide and a light one 77, whose half-strokes round up to 76 and 39:
-- | one and a half tall letters, 1681.5, round up to 1682. Text gaps: 400
-- | on the heavy line, 363 on the light, 362 on the dashed.
module Test.Features.LayoutCoordinatedSpacing
  ( layoutCoordinatedSpacingSpec
  ) where

import Prelude

import Data.Either (Either, either)
import Data.Lazy (force)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Variant (Variant)
import Domain.Diagram (Role(..))
import Domain.Geometry (Units, fromInt, toBigInt)
import Domain.Primitive (Pattern(..), mkStroke, rightward)
import Domain.TextMetrics (Length, TextMetrics, mkLength, noLength)
import Effect.Aff (Aff)
import Features.Layout.Clearance (clearBeyond)
import Features.Layout.CoordinationSpacing
  ( Margins
  , dashedDepth
  , edgeSteps
  , hangingSteps
  , labelBaseline
  , labelOffset
  , leftClearance
  , lineDepth
  , marginsOf
  , rightClearance
  , roomOf
  )
import Features.Layout.SlantSpacing (Support(..))
import Features.Layout.Style (Settings, Style, StyleErrors, mkStyle)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.Generators (at)
import Test.LayoutFixtures (fixtureSettings, referenceStyle)
import Test.Metrics (referenceMetrics)
import Test.Overlap
  ( Polygon
  , Vertex
  , partsPerUnit
  , strokeRectangle
  , textQuadrilateral
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutCoordinatedSpacingSpec ∷ Spec Unit
layoutCoordinatedSpacingSpec =
  describe "Features.Layout, joined modifiers' spacing" do
    it "works the depths, the base and the clearances from the fixed metric"
      do
        withMargins \margins → do
          lineDepth margins `shouldEqual` fromInt 1755
          labelBaseline margins `shouldEqual` fromInt 1392
          hangingSteps margins `shouldEqual` fromInt 32
          edgeSteps margins `shouldEqual` fromInt 33
          leftClearance margins (fromInt 0) `shouldEqual` fromInt 980
          rightClearance margins `shouldEqual` fromInt 0
    it "stands it e + 1.5 T down, rounded up, under heavy, light and leg"
      $ deferred \_ → withStyle oddMetrics oddSettings \style →
          map (depthIn style)
            [ UnderWords Primary, UnderWords Secondary, UnderLeg ]
            `shouldEqual` map fromInt [ 1758, 1721, 1721 ]
    it "takes e from the line, not the slant, and a leg's from its branch"
      $ deferred \_ → withStyle oddMetrics oddSettings \style →
          { heavyUnderLight: dashedDepth style (UnderWords Primary) Secondary
              Connector
          , lightUnderHeavy: dashedDepth style (UnderWords Secondary) Primary
              Connector
          , heavyLeg: dashedDepth style UnderLeg Primary Connector
          }
            `shouldEqual`
              { heavyUnderLight: fromInt 1758
              , lightUnderHeavy: fromInt 1721
              , heavyLeg: fromInt 1758
              }
    it "stands it below the font's descent where that is deeper" $ deferred \_ →
      withStyle (oddMetrics { descent = lengthOf 1600 }) oddSettings \style →
        map (depthIn style)
          [ UnderWords Primary, UnderWords Secondary, UnderLeg ]
          `shouldEqual` map fromInt [ 2783, 2820, 1721 ]
    it "takes D from the line's edge where the descent reaches less far"
      $ deferred \_ →
          withStyle oddMetrics (oddSettings { textGap = fromInt 700 })
            \style → depthIn style (UnderWords Primary) `shouldEqual`
              fromInt 1959
    it "keeps the label's ink a hair below a heavy line, text gap 500" do
      withNarrowGaps \style → do
        let margins = marginsOf style (UnderWords Primary) Secondary Connector
        lineDepth margins `shouldEqual` fromInt 1758
        labelClearsHanging margins (fromInt 0) `shouldEqual` Just true
        labelClearsHanging margins (fromInt (-1)) `shouldEqual` Just false
    it "makes the gap as wide as lets the label clear both slants, no less" do
      withMargins \margins → do
        let
          clearances =
            { left: leftClearance margins (fromInt 0)
            , right: rightClearance margins
            }
          width = roomOf clearances (fromInt 2880)
          offset = labelOffset clearances width (fromInt 2880)
          narrower = width <> fromInt (-1)
        width `shouldEqual` fromInt 3860
        clears margins width offset
          `shouldEqual` Just { left: true, right: true }
        clears margins narrower offset
          `shouldEqual` Just { left: true, right: false }
        clears margins narrower (offset <> fromInt (-1))
          `shouldEqual` Just { left: false, right: true }
    it "centers the label in an odd room left over, the half rounded down"
      $ deferred \_ →
          labelOffset { left: fromInt 980, right: fromInt 0 } (fromInt 3867)
            (fromInt 2880)
            `shouldEqual` fromInt 983

-- | The dashed line's depth for `Secondary` conjuncts and a `Connector`
-- | line hanging with the support given.
depthIn ∷ Style → Support → Units
depthIn style support = dashedDepth style support Secondary Connector

-- | The margins of `Secondary` conjuncts under a heavy line and a
-- | `Connector` line, in the fixtures' style, the check run when the test
-- | runs.
withMargins ∷ (Margins → Aff Unit) → Aff Unit
withMargins check = deferred checked
  where
  checked _ = either fail (check <<< marginsIn) (force referenceStyle)
  marginsIn style = marginsOf style (UnderWords Primary) Secondary Connector

-- | The fixed metric at 1600 with a tall letter of 1121.
oddMetrics ∷ TextMetrics
oddMetrics = referenceMetrics { tallLetter = lengthOf 1121 }

-- | The fixtures' settings with a heavy line 151 wide and a light one 77.
oddSettings ∷ Settings
oddSettings = fixtureSettings
  { lines =
      { primary: { width: fromInt 151, dashed: false }
      , secondary: { width: fromInt 77, dashed: false }
      , connector: { width: fromInt 75, dashed: true }
      }
  }

lengthOf ∷ Int → Length
lengthOf count = fromMaybe noLength (mkLength (fromInt count))

-- | The style for the metrics and settings, or the test failed.
withStyle ∷ TextMetrics → Settings → (Style → Aff Unit) → Aff Unit
withStyle metrics settings check = either (fail <<< show) check checked
  where
  checked = mkStyle metrics settings ∷ Either (Variant (StyleErrors ())) Style

-- | The fixtures' style with C12's failing settings (P2-T04b review 5,
-- | F4): a hang gap of 76 and a text gap of 500.
withNarrowGaps ∷ (Style → Aff Unit) → Aff Unit
withNarrowGaps check = deferred checked
  where
  narrow = fixtureSettings { hangGap = fromInt 76, textGap = fromInt 500 }
  checked _ = withStyle referenceMetrics narrow check

-- | Whether the ink box of "and", moved down by the amount given, lies a
-- | hair below the heavy line, 150 wide, centered at 0.
labelClearsHanging ∷ Margins → Units → Maybe Boolean
labelClearsHanging margins moved = do
  label ← labelAt margins (fromInt 0)
  stroke ← mkStroke (fromInt 150) Solid
  line ← strokeRectangle { from: at (-10000) 0, to: at 10000 0, stroke }
  pure (clearBeyond margins.hair line (map (lowered moved) label))

-- | Whether "and", starting the offset given right of a slant 75 wide
-- | through the line at 0, lies a hair beyond it, and beyond a parallel
-- | slant the width given to its right.
clears
  ∷ Margins
  → Units
  → Units
  → Maybe { left ∷ Boolean, right ∷ Boolean }
clears margins width offset = do
  label ← labelAt margins offset
  stroke ← mkStroke (fromInt 75) Solid
  slant ← strokeRectangle { from: at 0 0, to: at 1782 3024, stroke }
  pure
    { left: clearBeyond margins.hair slant label
    , right: clearBeyond margins.hair label (map (shifted width) slant)
    }

-- | The ink box of "and", a tall letter above its base and nothing below,
-- | its start the offset given along the line, on the labels' baseline.
labelAt ∷ Margins → Units → Maybe Polygon
labelAt margins offset = map (map placed) quadrilateral
  where
  placed vertex = shifted offset (lowered (labelBaseline margins) vertex)
  quadrilateral = textQuadrilateral
    { start: at 0 0
    , direction: rightward
    , advance: BigInt.fromInt 2880
    , above: toBigInt margins.tall
    , below: BigInt.fromInt 0
    }

shifted ∷ Units → Vertex → Vertex
shifted x vertex = vertex { x = vertex.x + inCornerParts x }

lowered ∷ Units → Vertex → Vertex
lowered y vertex = vertex { y = vertex.y + inCornerParts y }

inCornerParts ∷ Units → BigInt
inCornerParts units = partsPerUnit * toBigInt units
