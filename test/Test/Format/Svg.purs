module Test.Format.Svg (svgSpec) where

import Prelude

import Data.Either (Either(..), isRight)
import Data.Maybe (Maybe(..))
import Domain.Geometry (boxOf, fromInt, negateUnits)
import Domain.Primitive (Pattern(..))
import Format.Svg (serialize)
import Format.Svg.Number (formatUnits)
import Test.Deferred (deferred)
import Test.Format.Svg.EdgeCases (cornerDrawing, negativeZero)
import Test.Format.Svg.Fixtures
  ( documentOf
  , emptyDrawing
  , emptyViewport
  , header
  , invalid
  , labelDocumentWith
  , labelDrawing
  , laterInvalid
  , lineDrawing
  , mixedDrawing
  , render
  , sampleDash
  , style
  , unshaped
  , wideBounds
  )
import Test.Format.Svg.Embedding (embeddingSpec)
import Test.Format.Svg.Instance (instanceSpec)
import Test.Generators (at, pastDoublePrecision)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.Spec.Assertions.String (shouldContain, shouldNotContain)

svgSpec ∷ Spec Unit
svgSpec = describe "Format.Svg" do
  unitsSpec
  documentSpec
  viewportSpec
  characterSpec
  whitespaceSpec
  labelSpec
  instanceSpec
  embeddingSpec

unitsSpec ∷ Spec Unit
unitsSpec = describe "formatUnits" do
  it "prints thousandths exactly, with three decimals" $ deferred \_ → do
    map (formatUnits <<< fromInt) [ 0, 5, -5, 100, 1234, -1234, 16000 ]
      `shouldEqual`
        [ "0.000", "0.005", "-0.005", "0.100", "1.234", "-1.234", "16.000" ]
  it "prints 2^53 + 1 units without rounding" $ deferred \_ → do
    formatUnits pastDoublePrecision `shouldEqual` "9007199254740.993"
    formatUnits (negateUnits pastDoublePrecision)
      `shouldEqual` "-9007199254740.993"

documentSpec ∷ Spec Unit
documentSpec = describe "serialize" do
  it "writes a drawing with one solid segment" $ deferred \_ → do
    render style (lineDrawing Solid) `shouldEqual` Just
      ( Right $ header
          <> "<line x1=\"0.000\" y1=\"0.250\" x2=\"1.000\" y2=\"0.250\""
          <> " stroke=\"black\" stroke-width=\"0.150\"/>\n"
          <> "</svg>\n"
      )
  it "writes a corner as one polyline with a mitered join" $ deferred \_ → do
    documentOf (render style cornerDrawing) `shouldContain`
      ( "<polyline points=\"-0.300,-0.400 0.000,0.000 1.000,0.000\""
          <> " fill=\"none\" stroke=\"black\" stroke-width=\"0.075\""
          <> " stroke-linejoin=\"miter\" stroke-miterlimit=\"2\"/>\n"
      )
  it "writes the dash and gap carried by a dashed stroke" $ deferred \_ → do
    documentOf (render style (lineDrawing sampleDash))
      `shouldContain` "stroke-dasharray=\"0.650 0.303\""
  it "gives a solid stroke no dash array" $ deferred \_ → do
    documentOf (render style (lineDrawing Solid))
      `shouldContain` "stroke-width=\"0.150\"/>"
    documentOf (render style (lineDrawing Solid))
      `shouldNotContain` "stroke-dasharray"
  it "writes the same drawing the same way twice" $ deferred \_ → do
    render style (lineDrawing sampleDash)
      `shouldEqual` render style (lineDrawing sampleDash)
  it "writes every primitive of a mixed drawing, in order" $ deferred \_ → do
    render style mixedDrawing `shouldEqual` Just
      ( Right $ header
          <> "<line x1=\"0.000\" y1=\"0.250\" x2=\"1.000\" y2=\"0.250\""
          <> " stroke=\"black\" stroke-width=\"0.150\"/>\n"
          <> "<text x=\"0.100\" y=\"0.200\" font-family=\"serif\""
          <> " font-size=\"1.200\""
          <> unshaped
          <> ">first</text>\n"
          <> "<line x1=\"1.000\" y1=\"0.500\" x2=\"0.000\" y2=\"0.000\""
          <> " stroke=\"black\" stroke-width=\"0.150\""
          <> " stroke-dasharray=\"0.650 0.303\"/>\n"
          <> "<text x=\"0.100\" y=\"0.200\""
          <> " transform=\"rotate(90.00 0.100 0.200)\" font-family=\"serif\""
          <> " font-size=\"1.200\""
          <> unshaped
          <> ">second</text>\n"
          <> "</svg>\n"
      )

viewportSpec ∷ Spec Unit
viewportSpec = describe "the viewport" do
  it "is the bounds grown by the margin" $ deferred \_ → do
    documentOf (render style (Just (emptyDrawing wideBounds)))
      `shouldContain` "viewBox=\"-0.100 -0.100 1.200 0.700\""
  it "refuses bounds of zero height with no margin" $ deferred \_ → do
    serialize (style { margin = fromInt 0 }) (emptyDrawing flatBounds)
      `shouldEqual` emptyViewport 1000 0
  it "accepts the same bounds with a margin of one unit" $ deferred \_ → do
    documentOf (render (style { margin = fromInt 1 }) (Just flat))
      `shouldContain` "viewBox=\"-0.001 -0.001 1.002 0.002\""
  it "refuses a margin that shrinks the bounds to nothing" $ deferred \_ → do
    serialize (style { margin = fromInt (-250) }) (emptyDrawing wideBounds)
      `shouldEqual` emptyViewport 500 0
  it "moves the origin inward under a negative margin" $ deferred \_ → do
    render (style { margin = fromInt (-100) }) (Just (emptyDrawing wideBounds))
      `shouldEqual` Just
        ( Right $ "<svg xmlns=\"http://www.w3.org/2000/svg\""
            <> " viewBox=\"0.100 0.100 0.800 0.300\">\n"
            <> "</svg>\n"
        )
  it "refuses bounds of zero width with no margin" $ deferred \_ → do
    serialize (style { margin = fromInt 0 }) (emptyDrawing narrowBounds)
      `shouldEqual` emptyViewport 0 500
  it "refuses a margin that takes the height below zero" $ deferred \_ → do
    serialize (style { margin = fromInt (-300) }) (emptyDrawing wideBounds)
      `shouldEqual` emptyViewport 400 (-100)
  it "refuses a margin that takes the width below zero" $ deferred \_ → do
    serialize (style { margin = fromInt (-300) }) (emptyDrawing tallBounds)
      `shouldEqual` emptyViewport (-100) 400
  where
  flatBounds = boxOf (at 0 0) (at 1000 0)
  narrowBounds = boxOf (at 0 0) (at 0 500)
  tallBounds = boxOf (at 0 0) (at 500 1000)
  flat = emptyDrawing flatBounds

characterSpec ∷ Spec Unit
characterSpec = describe "characters XML forbids" do
  it "refuses NUL, U+FFFE and a lone surrogate in label text" $ deferred \_ →
    map labeled [ "a\x0", "\xFFFE", "b\xD800" ] `shouldEqual`
      [ Just (invalid "a\x0" "\x0")
      , Just (invalid "\xFFFE" "\xFFFE")
      , Just (invalid "b\xD800" "\xD800")
      ]
  it "refuses NUL in the font family" $ deferred \_ → do
    serialize (style { fontFamily = "se\x0rif" }) (emptyDrawing wideBounds)
      `shouldEqual` invalid "se\x0rif" "\x0"
  it "accepts tab, newline and U+10000" $ deferred \_ → do
    map accepted [ "\t", "\n", "\x10000" ] `shouldEqual`
      [ Just true, Just true, Just true ]
  it "escapes the font family" $ deferred \_ → do
    documentOf (render (style { fontFamily = "A & \"B\"" }) quoted)
      `shouldContain` "font-family=\"A &amp; &quot;B&quot;\""
  it "escapes label text" $ deferred \_ → do
    documentOf (render style quoted)
      `shouldContain` ">a &lt; b &amp; &quot;c&quot;</text>"
  it "escapes a greater-than sign in label text and the font family"
    $ deferred \_ → do
        render (style { fontFamily = "A > B" }) (labelDrawing "c > d" 1 0)
          `shouldEqual` Just
            (Right (labelDocumentWith "A &gt; B" "c &gt; d"))
  it "refuses a forbidden character in a label after a valid one"
    $ deferred \_ → do
        render style laterInvalid `shouldEqual` Just (invalid "b\x0" "\x0")
  where
  labeled text = render style (labelDrawing text 1 0)
  accepted text = isRight <$> labeled text
  quoted = labelDrawing "a < b & \"c\"" 1 0

-- | XML turns a carriage return in text into a line feed, and a tab, line
-- | feed or carriage return in an attribute value into a space, so those
-- | are written as character references where the parser would change them.
whitespaceSpec ∷ Spec Unit
whitespaceSpec = describe "whitespace a parser would change" do
  it "writes a carriage return in label text as a reference" $ deferred \_ →
    labeled "a\rb" `shouldEqual` printed "serif" "a&#13;b"
  it "writes tab and line feed in label text unchanged" $ deferred \_ → do
    labeled "a\tb\nc" `shouldEqual` printed "serif" "a\tb\nc"
  it "writes tab, line feed and carriage return in the font family"
    $ deferred \_ → do
        render spaced (labelDrawing "word" 1 0)
          `shouldEqual` printed "A&#9;B&#10;C&#13;D" "word"
  where
  labeled text = render style (labelDrawing text 1 0)
  spaced = style { fontFamily = "A\tB\nC\rD" }
  printed fontFamily text = Just (Right (labelDocumentWith fontFamily text))

labelSpec ∷ Spec Unit
labelSpec = describe "labels" do
  it "writes horizontal text with no transform" $ deferred \_ → do
    labelDocument 1 0 `shouldEqual`
      ( header
          <> "<text x=\"0.100\" y=\"0.200\" font-family=\"serif\""
          <> " font-size=\"1.200\""
          <> unshaped
          <> ">word</text>\n"
          <> "</svg>\n"
      )
  it "turns off kerning, ligatures and optical sizing in a label, inline"
    $ deferred \_ → do
        documentOf (render style (labelDrawing "office" 1 0)) `shouldContain`
          ( "<text x=\"0.100\" y=\"0.200\" font-family=\"serif\""
              <> " font-size=\"1.200\" style=\"font-kerning: none;"
              <> " font-variant-ligatures: none; font-feature-settings:"
              <> " &quot;kern&quot; 0, &quot;liga&quot; 0, &quot;clig&quot; 0;"
              <> " font-optical-sizing: none\">office</text>\n"
          )
  it "rotates text that reads downward by 90 degrees" $ deferred \_ → do
    labelDocument 0 1 `shouldContain` rotation "90.00"
  it "rotates text along a diagonal by 45 degrees" $ deferred \_ → do
    labelDocument 1 1 `shouldContain` rotation "45.00"
  it "rotates text that reads leftward by 180 degrees" $ deferred \_ → do
    labelDocument (-1) 0 `shouldContain` rotation "180.00"
  it "rotates leftward text with a negative zero y by 180 degrees"
    $ deferred \_ → do
        render style (labelDrawing "word" (-1) =<< negativeZero)
          `shouldEqual` rotatedDocument "180.00"
  it "rotates downward text with a negative zero x by 90 degrees"
    $ deferred \_ → do
        render style (flip (labelDrawing "word") 1 =<< negativeZero)
          `shouldEqual` rotatedDocument "90.00"
  it "writes rightward text with a negative zero y with no transform"
    $ deferred \_ → do
        render style (labelDrawing "word" 1 =<< negativeZero)
          `shouldEqual` Just (Right (labelDocumentWith "serif" "word"))
  where
  labelDocument dx dy = documentOf (render style (labelDrawing "word" dx dy))
  rotation degrees = "<text x=\"0.100\" y=\"0.200\" transform=\"rotate("
    <> degrees
    <> " 0.100 0.200)\" font-family=\"serif\""
  rotatedDocument degrees = Just
    ( Right $ header
        <> rotation degrees
        <> " font-size=\"1.200\""
        <> unshaped
        <> ">word</text>\n"
        <> "</svg>\n"
    )
