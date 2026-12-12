-- | The settings for a configured font (T04b rulings 1 and 2): the text
-- | gap is Primary width / 2 + em / 16, the hang gap Primary width / 2
-- | + 3/8 em, every other spacing a fraction of the em rounded up to a
-- | whole unit, and the stroke widths absolute. No setting depends on the
-- | font's descent. Each expected value is worked by hand here.
module Test.Features.LayoutSettings (layoutSettingsSpec) where

import Prelude

import Domain.Geometry (Units, fromInt)
import Features.Layout.Style (Settings, settingsAt)
import Test.Deferred (deferred)
import Test.LayoutFixtures (fixtureSettings)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutSettingsSpec ∷ Spec Unit
layoutSettingsSpec = describe "Features.Layout.Settings, scaled by the em" do
  it "gives the settings at 1600: T03's values, the gaps from the width"
    $ deferred \_ → do
        -- textGap = 150 / 2 + 1600 / 16 = 75 + 100 = 175; hangGap = 75
        -- + 3 × 1600 / 8 = 75 + 600 = 675. slotGap 1600 / 2 = 800;
        -- wordPadding 1600 / 4 = 400; each divider 7 × 1600 / 8 = 1400;
        -- attachmentGap 1600 / 2 = 800; slantExtension 1600 / 4 = 400;
        -- possessiveLeg 3 × 1600 / 2 = 2400; bandHeight 1600 / 4 = 400;
        -- margin 5 × 1600 / 8 = 1000.
        lengthsOf (scaled 1600) `shouldEqual` map fromInt
          [ 1600
          , 175
          , 675
          , 800
          , 400
          , 1400
          , 1400
          , 1400
          , 800
          , 400
          , 2400
          , 400
          , 1000
          ]
  it "rounds a sixteenth of 1000 up: 62.5 becomes 63" $ deferred \_ → do
    -- textGap = 75 + ceil(62.5) = 138; hangGap = 75 + 3 × 1000 / 8 = 75
    -- + 375 = 450. slotGap 500; wordPadding 250; dividers 7 × 1000 / 8
    -- = 875; attachmentGap 500; slantExtension 250; possessiveLeg 3 ×
    -- 1000 / 2 = 1500; bandHeight 250; margin 5 × 1000 / 8 = 625.
    lengthsOf (scaled 1000) `shouldEqual` map fromInt
      [ 1000, 138, 450, 500, 250, 875, 875, 875, 500, 250, 1500, 250, 625 ]
  it "rounds every fraction of 1001 up" $ deferred \_ → do
    -- textGap = 75 + ceil(62.5625) = 138; hangGap = 75 + ceil(375.375)
    -- = 451. slotGap ceil(500.5) = 501; wordPadding ceil(250.25) = 251;
    -- dividers ceil(875.875) = 876; attachmentGap 501; slantExtension
    -- 251; possessiveLeg ceil(1501.5) = 1502; bandHeight 251; margin
    -- ceil(625.625) = 626.
    lengthsOf (scaled 1001) `shouldEqual` map fromInt
      [ 1001, 138, 451, 501, 251, 876, 876, 876, 501, 251, 1502, 251, 626 ]
  it "keeps the stroke widths absolute and the serif stack as family"
    $ deferred \_ → do
        linesOf (scaled 1000) `shouldEqual` absoluteLines
        linesOf (scaled 1600) `shouldEqual` absoluteLines
        (scaled 1600).fontFamily `shouldEqual`
          ( "\"Iowan Old Style\", \"Palatino Linotype\", Palatino, "
              <> "\"Book Antiqua\", Georgia, serif"
          )
  it "keeps the fixtures' T03 values, which state both gaps as 400"
    $ deferred \_ → do
        -- The fixtures keep T03's text gap of 400 explicitly, and a hang
        -- gap equal to it, so no hand-worked coordinate moves (T04b
        -- ruling 6).
        lengthsOf fixtureSettings `shouldEqual` map fromInt
          [ 1600
          , 400
          , 400
          , 800
          , 400
          , 1400
          , 1400
          , 1400
          , 800
          , 400
          , 2400
          , 400
          , 1000
          ]
        scaled 1600 `shouldEqual` fixtureSettings
          { textGap = fromInt 175, hangGap = fromInt 675 }
  where
  scaled size = settingsAt (fromInt size)
  absoluteLines =
    [ "(Units 150) Solid", "(Units 75) Solid", "(Units 75) Dotted" ]

lengthsOf ∷ Settings → Array Units
lengthsOf settings =
  [ settings.fontSize
  , settings.textGap
  , settings.hangGap
  , settings.slotGap
  , settings.wordPadding
  , settings.subjectDividerRise
  , settings.subjectDividerDrop
  , settings.objectDividerRise
  , settings.attachmentGap
  , settings.slantExtension
  , settings.possessiveLeg
  , settings.bandHeight
  , settings.margin
  ]

-- | Each role's width and pattern.
linesOf ∷ Settings → Array String
linesOf settings = map described
  [ settings.lines.primary, settings.lines.secondary, settings.lines.connector ]
  where
  described line = show line.width <> " " <> show line.pattern
