-- | A configured font's `embed.json` decoded (P2-T04c): the code points
-- | its `embed.woff` covers, against which a drawing that embeds the font
-- | is checked (ruling 2). `tools/fonts/build.py` writes the file, and
-- | `scripts/fonts.mjs` checks the WOFF's hash, where it was built from
-- | and the set. `builtFrom`, `file` and `sha256` are required and none is
-- | read here; any other field is refused, as `Format.Metrics` refuses
-- | one.
module Format.Embedding
  ( EmbeddingErrors
  , decodeEmbedding
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Bifunctor (lmap)
import Data.Either (Either)
import Data.Maybe (Maybe(..))
import Data.Set (Set)
import Data.Set as Set
import Data.Variant (Variant, inj)
import Format.Json
  ( DecodeFailure
  , Decoder
  , arrayOf
  , decodeText
  , field
  , fieldsBy
  , number
  , objectOf
  , refined
  , string
  , wholeNumber
  )
import Type.Proxy (Proxy(..))

type EmbeddingErrors r =
  (undecodableEmbedding ∷ NonEmptyArray DecodeFailure | r)

-- | The greatest Unicode code point, U+10FFFF.
lastCodePoint ∷ Int
lastCodePoint = 0x10FFFF

-- | The fields the file may hold.
knownFields ∷ Array String
knownFields = [ "builtFrom", "codePoints", "file", "sha256" ]

embedding ∷ Decoder (Set Int)
embedding = objectOf knownFields fieldsOf
  where
  fieldsOf fields = ado
    _ ← field "builtFrom" builtFrom fields
    codePoints ← field "codePoints" codePointList fields
    _ ← field "file" string fields
    _ ← field "sha256" string fields
    in Set.fromFoldable codePoints

-- | Where the WOFF came from: the font file's hash and the instance.
builtFrom ∷ Decoder Unit
builtFrom = objectOf [ "font", "instance" ] fieldsOf
  where
  fieldsOf fields = ado
    _ ← field "font" string fields
    _ ← field "instance" (fieldsBy axisCoordinate) fields
    in unit

codePointList ∷ Decoder (Array Int)
codePointList = (arrayOf codePoint) { expected = "an array of code points" }

codePoint ∷ Decoder Int
codePoint = refined "a code point from 0 to 1114111" inRange wholeNumber
  where
  inRange value =
    if value >= 0 && value <= lastCodePoint then Just value else Nothing

-- | The code points the WOFF covers, or every failure in the text.
decodeEmbedding
  ∷ ∀ r. String → Either (Variant (EmbeddingErrors r)) (Set Int)
decodeEmbedding text = lmap refuse (decodeText embedding text)
  where
  refuse failures = inj (Proxy ∷ Proxy "undecodableEmbedding") failures

-- | Any axis of the instance is a number.
axisCoordinate ∷ String → Decoder Number
axisCoordinate _ = number
