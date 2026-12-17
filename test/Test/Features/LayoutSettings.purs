-- | Em-scaled defaults and mark lengths measured in tall letters (G2b).
module Test.Features.LayoutSettings (layoutSettingsSpec) where

import Prelude

import Domain.Geometry (Units, fromInt)
import Features.Layout.Style (MarkLength(..), Settings, settingsAt)
import Test.Deferred (deferred)
import Test.LayoutFixtures (fixtureSettings)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutSettingsSpec ∷ Spec Unit
layoutSettingsSpec = describe "Features.Layout.Settings" do
  it "uses a 3/32 em edge gap and the em-scaled spacings at 1600"
    $ deferred \_ → do
        -- Half 150 plus 150 gives 225. The hang gap is 75 + 600.
        lengthsOf (scaled 1600) `shouldEqual` map fromInt
          [ 1600, 225, 675, 800, 400, 800, 2400, 400, 1000 ]
  it "rounds 3/32 em and 3/8 em up at 1000" $ deferred \_ → do
    -- Half 94 plus ceil(93.75) gives 141. The hang gap is 47 + 375.
    lengthsOf (scaled 1000) `shouldEqual` map fromInt
      [ 1000, 141, 422, 500, 250, 500, 1500, 250, 625 ]
  it "rounds every fraction of 1001 up" $ deferred \_ → do
    -- The text gap is 47 + ceil(93.84375), the hang gap 47 + ceil(375.375).
    -- The half and quarter are 501 and 251, 3/2 is 1502 and 5/8 is 626.
    lengthsOf (scaled 1001) `shouldEqual` map fromInt
      [ 1001, 141, 423, 501, 251, 501, 1502, 251, 626 ]
  it "rounds both stroke widths up at 1000 and at 1001" $ deferred \_ → do
    linesOf (scaled 1000) `shouldEqual` roundedLines
    linesOf (scaled 1001) `shouldEqual` roundedLines
  it "keeps the original stroke widths at 1600 and the serif family"
    $ deferred \_ → do
        linesOf (scaled 1600) `shouldEqual` originalLines
        (scaled 1600).fontFamily `shouldEqual`
          ( "\"Iowan Old Style\", \"Palatino Linotype\", Palatino, "
              <> "\"Book Antiqua\", Georgia, serif"
          )
  it "takes the dividers, complement tick and tail from the tall letter"
    $ deferred \_ → do
        let settings = scaled 1600
        [ settings.subjectDividerRise
        , settings.subjectDividerDrop
        , settings.objectDividerRise
        , settings.complementDividerRise
        , settings.slantExtension
        ] `shouldEqual` map HundredthsOfTallLetter [ 65, 65, 77, 84, 46 ]
  it "keeps the fixtures' explicit clearances" $ deferred \_ →
    lengthsOf fixtureSettings `shouldEqual` map fromInt
      [ 1600, 400, 400, 800, 400, 800, 2400, 400, 1000 ]
  where
  scaled size = settingsAt (fromInt size)
  roundedLines = [ "(Units 94) false", "(Units 47) false", "(Units 47) true" ]
  originalLines = [ "(Units 150) false", "(Units 75) false", "(Units 75) true" ]

lengthsOf ∷ Settings → Array Units
lengthsOf settings =
  [ settings.fontSize
  , settings.textGap
  , settings.hangGap
  , settings.slotGap
  , settings.wordPadding
  , settings.attachmentGap
  , settings.possessiveLeg
  , settings.bandHeight
  , settings.margin
  ]

-- | Each role's width and pattern.
linesOf ∷ Settings → Array String
linesOf settings = map described
  [ settings.lines.primary, settings.lines.secondary, settings.lines.connector ]
  where
  described line = show line.width <> " " <> show line.dashed
