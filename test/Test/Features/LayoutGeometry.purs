module Test.Features.LayoutGeometry (layoutGeometrySpec) where

import Prelude

import Data.Array as Array
import Data.Number (cos, pi, sin)
import Domain.Geometry
  ( Box
  , Offset(..)
  , Point(..)
  , Units
  , boxOf
  , fromInt
  , maxCorner
  , minCorner
  , toBigInt
  )
import Effect.Class (liftEffect)
import Features.Layout.Slant (slantDisplacement)
import Features.Layout.TextBox
  ( TextSize
  , angleAllowance
  , levelTextBox
  , slantedTextBox
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Generators (at)
import Test.QuickCheck (Result, quickCheckGen, (<?>))
import Test.QuickCheck.Gen (Gen, chooseInt)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutGeometrySpec ∷ Spec Unit
layoutGeometrySpec = describe "Features.Layout geometry" do
  slantSpec
  textBoxSpec

slantSpec ∷ Spec Unit
slantSpec = describe "slantDisplacement" do
  it "gives a span that is a multiple of 5 exactly" do
    -- 6480 / 5 = 1296 steps: (3 × 1296, 4 × 1296), length 5 × 1296 = 6480
    slantDisplacement (fromInt 6480) `shouldEqual` offset 3888 5184
    slantDisplacement (fromInt 5) `shouldEqual` offset 3 4
    slantDisplacement (fromInt 0) `shouldEqual` offset 0 0
  it "rounds a span one unit more up to the next multiple of 5" do
    -- ceil(6481 / 5) = 1297 steps: (3891, 5188), length 6485
    slantDisplacement (fromInt 6481) `shouldEqual` offset 3891 5188
    slantDisplacement (fromInt 1) `shouldEqual` offset 3 4
    slantDisplacement (fromInt 6) `shouldEqual` offset 6 8
  it "is always (3k, 4k) with 5k the least multiple of 5 covering the span" do
    liftEffect (quickCheckGen (coversSpan <$> chooseInt 0 1000000))

-- | The displacement is (3k, 4k) with 5(k − 1) < span ≤ 5k.
coversSpan ∷ Int → Result
coversSpan span = (onSlope && covering && leastCovering)
  <?> show { span, displacement }
  where
  displacement = slantDisplacement (fromInt span)
  Offset components = displacement
  dx = toBigInt components.x
  dy = toBigInt components.y
  onSlope = dx * four == dy * three
  covering = five * dx >= three * required
  leastCovering = five * dx < three * (required + five)
  required = BigInt.fromInt span
  three = BigInt.fromInt 3
  four = BigInt.fromInt 4
  five = BigInt.fromInt 5

textBoxSpec ∷ Spec Unit
textBoxSpec = describe "text boxes" do
  it "boxes a horizontal label from its baseline start" do
    -- x: 400 to 400 + 3840; y: -300 - 1280 to -300 + 320
    levelTextBox (extent 3840) (at 400 (-300))
      `shouldEqual` boxOf (at 400 (-1580)) (at 4240 20)
  it "boxes a slanted label from its exact corners, then the allowance" do
    -- Corners in fifths are 5 × start + p (3, 4) + q (-4, 3), for p in
    -- {0, 4800} and q in {-1280, 320}; 5 × start = (7040, 4220):
    --   (7040 + 5120, 4220 - 3840) = (12160, 380)
    --   (7040 - 1280, 4220 + 960) = (5760, 5180)
    --   (7040 + 14400 + 5120, 4220 + 19200 - 3840) = (26560, 19580)
    --   (7040 + 14400 - 1280, 4220 + 19200 + 960) = (20160, 24380)
    -- Least (5760, 380) / 5 = (1152, 76); greatest (26560, 24380) / 5 =
    -- (5312, 4876). Allowance ceil(4800 × 873 / 10^7) + 1 = 2.
    slantedTextBox (extent 4800) (at 1408 844)
      `shouldEqual` boxOf (at 1150 74) (at 5314 4878)
  it "rounds a slanted label's corners outward" do
    -- p in {0, 961}: corners (5120, -3840), (-1280, 960), (8003, 4),
    -- (1603, 4804). Least: floor(-1280 / 5) = -256, floor(-3840 / 5) =
    -- -768; greatest: ceil(8003 / 5) = 1601, ceil(4804 / 5) = 961.
    -- Allowance ceil(961 × 873 / 10^7) + 1 = 2.
    slantedTextBox (extent 961) (at 0 0)
      `shouldEqual` boxOf (at (-258) (-770)) (at 1603 963)
  it "allows for the printed angle by the farthest corner's distance" do
    -- d = advance + max(ascent, descent). 11454 × 873 = 9 999 342 < 10^7;
    -- 11455 × 873 = 10 000 215. So d = 10174 + 1280 = 11454 gives 2 and
    -- d = 10175 + 1280 = 11455 gives 3; d = 0 + 11455 gives 3 whether
    -- the descent or the ascent is the greater.
    map angleAllowance
      [ sized 0 0 0
      , sized 1 0 0
      , sized 10174 1280 320
      , sized 10175 1280 320
      , sized 0 320 11455
      , sized 0 11455 320
      ]
      `shouldEqual` map fromInt [ 1, 2, 2, 3, 3, 3 ]
  it "grows a box with a tall ascent enough for its upper corners" do
    -- The review's case (round 3, F3): advance 960, ascent 5 000 000,
    -- descent 320, start (0, 0). Corners in fifths (p (3, 4) + q (-4, 3),
    -- p in {0, 960}, q in {-5 000 000, 320}): (20 000 000, -15 000 000),
    -- (-1280, 960), (20 002 880, -14 996 160), (1600, 4800). Least
    -- (-1280, -15 000 000) / 5 = (-256, -3 000 000); greatest
    -- (20 002 880, 4800) / 5 = (4 000 576, 960). Allowance:
    -- d = 960 + 5 000 000 = 5 000 960; 5 000 960 × 873 / 10^7 = 436.58…,
    -- ceil 437, plus 1 = 438. At the printed 53.13°, the upper start
    -- corner lies at y = -5 000 000 × cos 53.13° ≈ -3 000 007.15, inside
    -- -3 000 438 (the advance alone allowed 2, giving -3 000 002).
    slantedTextBox (sized 960 5000000 320) (at 0 0)
      `shouldEqual` boxOf (at (-694) (-3000438)) (at 4001014 1398)
  it "a slanted box holds the exact corners, for any advance and start" do
    liftEffect (quickCheckGen (holdsCorners <$> genLabel))
  it "a slanted box holds the corners rotated by the printed angle" do
    liftEffect (quickCheckGen (holdsPrintedCorners <$> genLabel))

type GeneratedLabel = { extent ∷ TextSize, start ∷ Point }

genLabel ∷ Gen GeneratedLabel
genLabel = labelOf <$> chooseInt 0 1000000 <*> chooseInt 0 10000000
  <*> chooseInt 0 10000000
  <*> chooseInt (-1000000) 1000000
  <*> chooseInt (-1000000) 1000000
  where
  labelOf advance ascent descent x y =
    { extent:
        { advance: fromInt advance
        , ascent: fromInt ascent
        , descent: fromInt descent
        }
    , start: at x y
    }

holdsCorners ∷ GeneratedLabel → Result
holdsCorners label = Array.all (inFifths box) corners
  <?> show { label: show label.start, box, corners: map show corners }
  where
  box = slantedTextBox label.extent label.start
  corners = exactCorners label

-- | The box holds every corner as the SVG writer draws it, rotated about
-- | the start by the printed angle.
holdsPrintedCorners ∷ GeneratedLabel → Result
holdsPrintedCorners label = Array.all inside corners
  <?> show { label: show label.start, box, corners }
  where
  box = slantedTextBox label.extent label.start
  Point least = minCorner box
  Point greatest = maxCorner box
  corners = printedCorners label
  inside corner = asNumber least.x <= corner.x
    && corner.x <= asNumber greatest.x
    && asNumber least.y <= corner.y
    && corner.y <= asNumber greatest.y

-- | Start + p (cos θ, sin θ) + q (-sin θ, cos θ) for θ the printed angle,
-- | p in {0, advance} and q in {-ascent, descent}.
printedCorners ∷ GeneratedLabel → Array { x ∷ Number, y ∷ Number }
printedCorners { extent: size, start: Point start } = do
  along ← [ 0.0, asNumber size.advance ]
  across ← [ negate (asNumber size.ascent), asNumber size.descent ]
  pure
    { x: asNumber start.x + along * cosine - across * sine
    , y: asNumber start.y + along * sine + across * cosine
    }
  where
  radians = printedDegrees * pi / halfTurnDegrees
  cosine = cos radians
  sine = sin radians

-- | The angle `Format.Svg` prints for (3, 4), and degrees in half a turn.
printedDegrees ∷ Number
printedDegrees = 53.13

halfTurnDegrees ∷ Number
halfTurnDegrees = 180.0

asNumber ∷ Units → Number
asNumber = BigInt.toNumber <<< toBigInt

-- | The corners of a label along (3, 4), in fifths of a unit:
-- | 5 × start + p (3, 4) + q (-4, 3).
exactCorners ∷ GeneratedLabel → Array { x ∷ BigInt, y ∷ BigInt }
exactCorners { extent: size, start: Point start } = do
  along ← [ zero, toBigInt size.advance ]
  across ← [ negate (toBigInt size.ascent), toBigInt size.descent ]
  pure
    { x: five * toBigInt start.x + three * along - four * across
    , y: five * toBigInt start.y + four * along + three * across
    }
  where
  three = BigInt.fromInt 3
  four = BigInt.fromInt 4
  five = BigInt.fromInt 5

inFifths ∷ Box → { x ∷ BigInt, y ∷ BigInt } → Boolean
inFifths box corner = least.x <= corner.x && corner.x <= greatest.x
  && least.y <= corner.y
  && corner.y <= greatest.y
  where
  least = fifths (minCorner box)
  greatest = fifths (maxCorner box)
  fifths (Point point) =
    { x: BigInt.fromInt 5 * toBigInt point.x
    , y: BigInt.fromInt 5 * toBigInt point.y
    }

extent ∷ Int → TextSize
extent advance = sized advance 1280 320

sized ∷ Int → Int → Int → TextSize
sized advance ascent descent =
  { advance: fromInt advance
  , ascent: fromInt ascent
  , descent: fromInt descent
  }

offset ∷ Int → Int → Offset
offset x y = Offset { x: fromInt x, y: fromInt y }
