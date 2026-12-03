-- | A font's `embed.json` decoded (P2-T04c): the code points its
-- | `embed.woff` covers, which a drawing that embeds the font is checked
-- | against. The committed EB Garamond file decodes to exactly the set
-- | "Before the session" names; any other field, a missing one, and a
-- | number that is no code point are refused with their paths.
module Test.Format.Embedding (embeddingDecodingSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (bimap)
import Data.Either (Either(..))
import Data.Set as Set
import Data.String (Pattern(..), Replacement(..), replace)
import Data.Variant (match)
import Effect.Class (liftEffect)
import Format.Embedding (decodeEmbedding)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)
import Program.Messages (decodeLine)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

embeddingDecodingSpec ∷ Spec Unit
embeddingDecodingSpec = describe "Format.Embedding" do
  it "decodes the committed eb-garamond embed.json to its 197 code points" do
    text ← committed
    outcomeOf text `shouldEqual` Right expectedCodePoints
    map Array.length (outcomeOf text) `shouldEqual` Right 197
  it "refuses a field it does not know" do
    text ← committed
    outcomeOf (withExtraField text) `shouldEqual` Left [ unknownField ]
  it "refuses a missing list of code points" $ deferred \_ →
    outcomeOf minimal `shouldEqual` Left [ missingCodePoints ]
  it "refuses a number that is no code point, at its index" $ deferred \_ →
    outcomeOf (withCodePoints "[ 32, 1114112, -1, 3.5 ]")
      `shouldEqual` Left outOfRange
  where
  committed =
    liftEffect (readTextFile UTF8 "assets/fonts/eb-garamond/embed.json")

-- | U+0020 to U+007E, U+00A0 to U+00FF, the en and em dashes and the
-- | curly quotes, in order.
expectedCodePoints ∷ Array Int
expectedCodePoints = Array.range 0x20 0x7E <> Array.range 0xA0 0xFF
  <> [ 0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D ]

unknownField ∷ String
unknownField = "extra: expected no such field, found 1"

missingCodePoints ∷ String
missingCodePoints =
  "codePoints: expected an array of code points, found nothing"

outOfRange ∷ Array String
outOfRange =
  [ notACodePoint 1 "1114112", notACodePoint 2 "-1", notACodePoint 3 "3.5" ]

-- | Every field but `codePoints`.
minimal ∷ String
minimal = "{ \"builtFrom\": { \"font\": \"ab\","
  <> " \"instance\": { \"wght\": 400 } }"
  <> ", \"file\": \"embed.woff\", \"sha256\": \"cd\" }"

-- | The failure for a number at the index that is no code point.
notACodePoint ∷ Int → String → String
notACodePoint index found = "codePoints[" <> show index
  <> "]: expected a code point from 0 to 1114111, found "
  <> found

withExtraField ∷ String → String
withExtraField text =
  replace (Pattern "\"file\"") (Replacement "\"extra\": 1, \"file\"") text

withCodePoints ∷ String → String
withCodePoints list = replace (Pattern "\"file\"")
  (Replacement ("\"codePoints\": " <> list <> ", \"file\""))
  minimal

-- | The code points in order, or each failure as the command prints it.
outcomeOf ∷ String → Either (Array String) (Array Int)
outcomeOf text = bimap failureLines Set.toUnfoldable (decodeEmbedding text)
  where
  failureLines = match
    { undecodableEmbedding: map decodeLine <<< NonEmptyArray.toArray }
