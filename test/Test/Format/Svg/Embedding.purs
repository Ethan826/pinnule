-- | A drawing with its font embedded (P2-T04c rulings 1 and 2): one
-- | `<style>` element after the `svg` element's start, holding one
-- | `@font-face` rule that names the font's family and gives its WOFF as
-- | a base64 `data:` URL; and a label holding a code point the embedded
-- | font does not cover is refused, naming the label and the code point.
-- | Without a font to embed, nothing is checked and nothing is added.
module Test.Format.Svg.Embedding (embeddingSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), isRight)
import Data.Maybe (Maybe(..))
import Data.Set (Set)
import Data.Set as Set
import Data.String (Pattern(..), Replacement(..), replace)
import Data.Variant (inj)
import Domain.FontInstance (mkFontWeight)
import Format.Base64 (encodeBytes)
import Format.Svg (EmbeddedFont, Style)
import Test.Deferred (deferred)
import Test.Format.Svg.Fixtures
  ( Outcome
  , header
  , labelDocumentWith
  , labelDrawing
  , render
  , style
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

embeddingSpec ∷ Spec Unit
embeddingSpec = describe "the embedded font" do
  it "is one @font-face rule after the svg element's start, exactly"
    $ deferred \_ → do
        render (embedding "EB Garamond") word `shouldEqual` Just (Right plain)
  it "asks for the weight the font was measured at" $ deferred \_ → do
    render (weighted unit) word `shouldEqual` Just (Right weightedDocument)
  it "escapes the family as a CSS string that XML reads back as it is"
    (deferred escapesFamily)
  it "draws words whose code points the font covers" $ deferred \_ → do
    map drawn [ "naïve", "Æsop", "—‘’“”–" ] `shouldEqual` [ true, true, true ]
  it "refuses a word holding a code point it does not cover, naming both"
    $ deferred \_ → do
        refusal "Đorđe" `shouldEqual` Just (uncovered "Đorđe" 0x110)
        refusal "日本" `shouldEqual` Just (uncovered "日本" 0x65E5)
        refusal "a𝔄" `shouldEqual` Just (uncovered "a𝔄" 0x1D504)
  it "is not checked or written without a font to embed" $ deferred \_ → do
    render style (labelDrawing "Đorđe" 1 0)
      `shouldEqual` Just (Right (labelDocumentWith "serif" "Đorđe"))
  where
  escapesFamily _ =
    render (embedding "a\"b<c\\d&e") word `shouldEqual` Just (Right escaped)
  word = labelDrawing "word" 1 0
  refusal text = render (embedding "EB Garamond") (labelDrawing text 1 0)
  drawn text = map isRight (refusal text) == Just true

-- | The code points of `assets/fonts/eb-garamond/embed.json`.
embeddedSet ∷ Set Int
embeddedSet = Set.fromFoldable
  ( Array.range 0x20 0x7E <> Array.range 0xA0 0xFF
      <> [ 0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D ]
  )

-- | The document of "word" with EB Garamond embedded, no weight given.
plain ∷ String
plain = withStyle (fontFace "\"EB Garamond\"" "")
  (labelDocumentWith "serif" "word")

-- | The document of "word" with EB Garamond embedded at weight 400.
weightedDocument ∷ String
weightedDocument = withStyle (fontFace "\"EB Garamond\"" "font-weight: 400; ")
  (withWeight (labelDocumentWith "serif" "word"))

-- | The document of "word" with a family that needs escaping.
escaped ∷ String
escaped = withStyle (fontFace "\"a\\22 b\\3c c\\5c d\\26 e\"" "")
  (labelDocumentWith "serif" "word")

-- | The style embedding EB Garamond at weight 400, made when a test asks.
weighted ∷ Unit → Style
weighted _ = (embedding "EB Garamond")
  { fontInstance = style.fontInstance { weight = mkFontWeight 400.0 } }

-- | "foo" as the font's bytes, "Zm9v" in base64.
fontNamed ∷ String → EmbeddedFont
fontNamed family =
  { family, woff: encodeBytes [ 102, 111, 111 ], codePoints: embeddedSet }

embedding ∷ String → Style
embedding family = style { embeddedFont = Just (fontNamed family) }

fontFace ∷ String → String → String
fontFace family weight = "<style>@font-face { font-family: " <> family
  <> "; "
  <> weight
  <> "src: url(\"data:font/woff;base64,Zm9v\") format(\"woff\"); }"
  <> "</style>\n"

withStyle ∷ String → String → String
withStyle element document =
  replace (Pattern header) (Replacement (header <> element)) document

-- | The label's weight, after its size, as `Format.Svg.Element` writes it.
withWeight ∷ String → String
withWeight document = replace (Pattern size)
  (Replacement (size <> " font-weight=\"400\""))
  document
  where
  size = " font-size=\"12.00\""

uncovered ∷ String → Int → Outcome
uncovered text codePoint = Left
  (inj (Proxy ∷ Proxy "uncoveredCharacter") { text, codePoint })
