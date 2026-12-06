-- | Text in UTF-8 (P2-T08 review 1, F6): at each length's bounds, past
-- | the surrogates and for a lone surrogate, the bytes are exactly those
-- | Node writes for the text, and so those of a report written as UTF-8.
module Test.Format.Utf8 (utf8Spec) where

import Prelude

import Data.Traversable (for)
import Effect (Effect)
import Effect.Class (liftEffect)
import Format.Utf8 (utf8Bytes)
import Node.Buffer (fromString, toArray)
import Node.Encoding (Encoding(..))
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | Each length's first and last code point, the code points around the
-- | surrogates, an astral one, each lone surrogate, and a mix.
samples ∷ Array String
samples =
  [ ""
  , "\x0"
  , "A"
  , "\x7F"
  , "\x80"
  , "\x7FF"
  , "\x800"
  , "\xD7FF"
  , "\xE000"
  , "\xFFFD"
  , "\xFFFF"
  , "\x10000"
  , "\x1F600"
  , "\x10FFFF"
  , "a\xD800b"
  , "\xDFFF"
  , "| H01 | caf\xE9 \x2014 \x1F600 |\n"
  ]

utf8Spec ∷ Spec Unit
utf8Spec = describe "Format.Utf8" do
  it "gives Node's bytes for each sample" $ deferred \_ → do
    expected ← liftEffect (for samples nodeBytes)
    map utf8Bytes samples `shouldEqual` expected
  it "writes a lone surrogate as U+FFFD" $ deferred \_ →
    utf8Bytes "a\xD800" `shouldEqual` [ 0x61, 0xEF, 0xBF, 0xBD ]

-- | The bytes Node writes for the text in UTF-8.
nodeBytes ∷ String → Effect (Array Int)
nodeBytes text = fromString text UTF8 >>= toArray
