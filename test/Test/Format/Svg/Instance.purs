-- | A label asks for the instance its font was measured at (T04 round 3,
-- | F10): the weight as `font-weight`, after `font-size`, and every other
-- | axis as `font-variation-settings` after the shaping settings in the
-- | inline style.
module Test.Format.Svg.Instance (instanceSpec) where

import Prelude

import Data.Map as Map
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Domain.FontInstance
  ( FontInstance
  , axisTagText
  , mkAxisTag
  , mkAxisValue
  , mkFontWeight
  )
import Format.Svg (Style)
import Test.Deferred (deferred)
import Test.Format.Svg.Fixtures (documentOf, labelDrawing, render, style)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.Spec.Assertions.String (shouldContain, shouldNotContain)

instanceSpec ∷ Spec Unit
instanceSpec = describe "the font's instance" do
  it "writes a weight of 700 and two other axes, exactly" $ deferred \_ → do
    labelIn
      (instanceOf (Just 700.0) [ Tuple "slnt" (-8.0), Tuple "opsz" 12.0 ])
      `shouldContain`
        ( textStart
            <> " font-weight=\"700\""
            <> shaping
            <> "; font-variation-settings: &quot;opsz&quot; 12,"
            <> " &quot;slnt&quot; -8\">word</text>\n"
        )
  it "writes a weight alone with no variation settings" $ deferred \_ → do
    labelIn (instanceOf (Just 400.0) []) `shouldContain`
      (textStart <> " font-weight=\"400\"" <> shaping <> "\">word</text>\n")
  it "writes other axes alone with no weight" $ deferred \_ → do
    let
      document = labelIn (instanceOf Nothing [ Tuple "opsz" 12.0 ])
    document `shouldNotContain` "font-weight"
    document `shouldContain`
      ( textStart
          <> shaping
          <> "; font-variation-settings: &quot;opsz&quot; 12\">word</text>\n"
      )
  it "turns automatic optical sizing off and writes a pinned opsz as set"
    $ deferred \_ → do
        labelIn (instanceOf Nothing [ Tuple "opsz" 12.0 ]) `shouldContain`
          ( "&quot;clig&quot; 0; font-optical-sizing: none;"
              <> " font-variation-settings: &quot;opsz&quot; 12\""
          )
  it "builds a tag of a letter, then letters, digits or trailing spaces" do
    map (map axisTagText <<< mkAxisTag) [ "opsz", "A1b2", "ab  ", "a   " ]
      `shouldEqual` [ Just "opsz", Just "A1b2", Just "ab  ", Just "a   " ]
  it "builds no tag from wght, a leading digit or space, or an inner space" do
    map mkAxisTag [ "wght", "1abc", " abc", "a b ", "ab c", "    ", "wd\"h" ]
      `shouldEqual`
        [ Nothing, Nothing, Nothing, Nothing, Nothing, Nothing, Nothing ]
  it "builds no tag of three characters or of five" do
    map mkAxisTag [ "abc", "abcde", "ab   " ]
      `shouldEqual` [ Nothing, Nothing, Nothing ]
  it "builds no weight below 1 or above 1000" do
    map (map show <<< mkFontWeight) [ 0.5, 1.0, 1000.0, 1000.5 ]
      `shouldEqual`
        [ Nothing, Just "(FontWeight 1)", Just "(FontWeight 1000)", Nothing ]
  it "writes a fractional weight and opsz as decoded, exactly" $ deferred \_ →
    labelIn (instanceOf (Just 425.5) [ Tuple "opsz" 10.5 ]) `shouldContain`
      ( textStart
          <> " font-weight=\"425.5\""
          <> shaping
          <> "; font-variation-settings: &quot;opsz&quot; 10.5\">word</text>\n"
      )
  it "builds no coordinate below -32768 or from 32768" do
    map (map show <<< mkAxisValue) [ -32768.5, -32768.0, 32767.5, 32768.0 ]
      `shouldEqual`
        [ Nothing
        , Just "(AxisValue -32768)"
        , Just "(AxisValue 32767.5)"
        , Nothing
        ]
  where
  textStart = "<text x=\"0.100\" y=\"0.200\" font-family=\"serif\""
    <> " font-size=\"1.200\""
  shaping = " style=\"font-kerning: none; font-variant-ligatures: none;"
    <> " font-feature-settings: &quot;kern&quot; 0, &quot;liga&quot; 0,"
    <> " &quot;clig&quot; 0; font-optical-sizing: none"

-- | The one-label document in the style at the instance, or why not.
labelIn ∷ Maybe FontInstance → String
labelIn fontInstance = documentOf (fontInstance >>= rendered)
  where
  rendered chosen = render (styleAt chosen) (labelDrawing "word" 1 0)

styleAt ∷ FontInstance → Style
styleAt chosen = style { fontInstance = chosen }

-- | The instance with the weight and the other axes, if all are valid.
instanceOf
  ∷ Maybe Number → Array (Tuple String Number) → Maybe FontInstance
instanceOf weight axes = ado
  chosenWeight ← traverse mkFontWeight weight
  tagged ← traverse tagOf axes
  in { weight: chosenWeight, axes: Map.fromFoldable tagged }
  where
  tagOf (Tuple tag value) = Tuple <$> mkAxisTag tag <*> mkAxisValue value
