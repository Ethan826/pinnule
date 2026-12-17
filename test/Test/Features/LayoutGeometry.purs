module Test.Features.LayoutGeometry (layoutGeometrySpec) where

import Prelude

import Domain.Geometry (Offset(..), boxOf, fromInt)
import Features.Layout.Slant (slantDisplacement)
import Features.Layout.TextBox
  ( TextSize
  , angleAllowance
  , levelTextBox
  , slantedTextBox
  )
import Test.Deferred (deferred)
import Test.Features.LayoutGeometryProperties
  ( slantProperties
  , textBoxProperties
  )
import Test.Generators (at)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.Tier.FastSampled (smallChecks)

layoutGeometrySpec ∷ Spec Unit
layoutGeometrySpec = describe "Features.Layout geometry" do
  slantSpec
  textBoxSpec

slantSpec ∷ Spec Unit
slantSpec = describe "slantDisplacement" do
  it "gives a span that is a multiple of 65 exactly" $ deferred \_ → do
    -- 6500 is 100 steps of (33, 56), with length 65 each.
    slantDisplacement (fromInt 6500) `shouldEqual` offset 3300 5600
    slantDisplacement (fromInt 65) `shouldEqual` offset 33 56
    slantDisplacement (fromInt 0) `shouldEqual` offset 0 0
  it "rounds a span one unit more up to the next multiple of 65"
    $ deferred \_ → do
        -- ceil(6501 / 65) = 101 steps.
        slantDisplacement (fromInt 6501) `shouldEqual` offset 3333 5656
        slantDisplacement (fromInt 1) `shouldEqual` offset 33 56
        slantDisplacement (fromInt 66) `shouldEqual` offset 66 112
  smallChecks slantProperties

textBoxSpec ∷ Spec Unit
textBoxSpec = describe "text boxes" do
  it "boxes a horizontal label from its baseline start" $ deferred \_ → do
    -- x: 400 to 400 + 3840; y: -300 - 1280 to -300 + 320
    levelTextBox (extent 3840) (at 400 (-300))
      `shouldEqual` boxOf (at 400 (-1580)) (at 4240 20)
  it "boxes a slanted label from its exact corners, then the allowance"
    $ deferred \_ → do
        -- Corners are 65 × start + p (33, 56) + q (-56, 33). The
        -- least x and y numerators are 73600 and 12620; the greatest
        -- are 321600 and 334220. Divide by 65, round out and grow by 2.
        slantedTextBox (extent 4800) (at 1408 844)
          `shouldEqual` boxOf (at 1130 192) (at 4950 5144)
  it "rounds a slanted label's corners outward" $ deferred \_ → do
    -- Numerators reach from (-17920, -42240) to (103393, 64376).
    -- Divide by 65, round out and grow by 2 for the printed angle.
    slantedTextBox (extent 961) (at 0 0)
      `shouldEqual` boxOf (at (-278) (-652)) (at 1593 993)
  it "allows for the printed angle by the farthest corner's distance"
    $ deferred \_ → do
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
  it "grows a box with a tall ascent enough for its upper corners"
    $ deferred \_ → do
        -- The bounds' corner numerators run from (-17920, -165000000)
        -- to (280031680, 64320). Outward rounding over 65 gives
        -- (-276, -2538462) to (4308180, 990). The allowance uses the
        -- full 5 000 960 units of reach, giving 438.
        slantedTextBox (sized 960 5000000 320) (at 0 0)
          `shouldEqual` boxOf (at (-714) (-2538900)) (at 4308618 1428)
  smallChecks textBoxProperties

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
