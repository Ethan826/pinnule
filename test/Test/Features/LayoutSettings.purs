-- | The settings for a configured font (owner ruling R1, amending T04
-- | ruling 4): the text gap is descent + Primary width / 2 + em / 16, every
-- | other spacing a fraction of the em rounded up to a whole unit, and the
-- | stroke widths absolute. Each expected value is worked by hand here.
module Test.Features.LayoutSettings (layoutSettingsSpec) where

import Prelude

import Domain.Geometry (Units, fromInt)
import Features.Layout.Style (Settings, settingsAt)
import Test.LayoutFixtures (fixtureSettings)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutSettingsSpec ∷ Spec Unit
layoutSettingsSpec = describe "Features.Layout.Settings, scaled by the em" do
  it "gives EB Garamond's settings at 1600, T03's values but the gap" do
    -- Descent ceil(298 × 1600 / 1000) = 477. textGap = 477 + 150 / 2
    -- + 1600 / 16 = 477 + 75 + 100 = 652. slotGap 1600 / 2 = 800;
    -- wordPadding 1600 / 4 = 400; each divider 7 × 1600 / 8 = 1400;
    -- attachmentGap 1600 / 2 = 800; slantExtension 1600 / 4 = 400;
    -- bandHeight 1600 / 4 = 400; margin 5 × 1600 / 8 = 1000.
    lengthsOf (scaled 1600 477) `shouldEqual` map fromInt
      [ 1600, 652, 800, 400, 1400, 1400, 1400, 800, 400, 400, 1000 ]
  it "rounds a sixteenth of 1000 up: 62.5 becomes 63" do
    -- Descent ceil(298 × 1000 / 1000) = 298. textGap = 298 + 75
    -- + ceil(62.5) = 298 + 75 + 63 = 436. slotGap 500; wordPadding 250;
    -- dividers 7 × 1000 / 8 = 875; attachmentGap 500; slantExtension
    -- 250; bandHeight 250; margin 5 × 1000 / 8 = 625.
    lengthsOf (scaled 1000 298) `shouldEqual` map fromInt
      [ 1000, 436, 500, 250, 875, 875, 875, 500, 250, 250, 625 ]
  it "rounds every fraction of 1001 up" do
    -- Descent ceil(298 × 1001 / 1000) = ceil(298.298) = 299. textGap =
    -- 299 + 75 + ceil(62.5625) = 299 + 75 + 63 = 437. slotGap
    -- ceil(500.5) = 501; wordPadding ceil(250.25) = 251; dividers
    -- ceil(875.875) = 876; attachmentGap 501; slantExtension 251;
    -- bandHeight 251; margin ceil(625.625) = 626.
    lengthsOf (scaled 1001 299) `shouldEqual` map fromInt
      [ 1001, 437, 501, 251, 876, 876, 876, 501, 251, 251, 626 ]
  it "keeps the stroke widths absolute and the serif stack as family" do
    linesOf (scaled 1000 298) `shouldEqual` absoluteLines
    linesOf (scaled 1600 477) `shouldEqual` absoluteLines
    (scaled 1600 477).fontFamily `shouldEqual`
      ( "\"Iowan Old Style\", \"Palatino Linotype\", Palatino, "
          <> "\"Book Antiqua\", Georgia, serif"
      )
  it "reproduces the fixtures' T03 values at 1600, which state textGap 400" do
    -- The fixed metric's descent at 1600 is 320, so R1 would give 320
    -- + 75 + 100 = 495; the fixtures keep T03's 400 explicitly.
    lengthsOf fixtureSettings `shouldEqual` map fromInt
      [ 1600, 400, 800, 400, 1400, 1400, 1400, 800, 400, 400, 1000 ]
    scaled 1600 320 `shouldEqual` fixtureSettings { textGap = fromInt 495 }
  where
  scaled size descent =
    settingsAt { fontSize: fromInt size, descent: fromInt descent }
  absoluteLines =
    [ "(Units 150) Solid", "(Units 75) Solid", "(Units 75) Dotted" ]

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

-- | Each role's width and pattern.
linesOf ∷ Settings → Array String
linesOf settings = map described
  [ settings.lines.primary, settings.lines.secondary, settings.lines.connector ]
  where
  described line = show line.width <> " " <> show line.pattern
