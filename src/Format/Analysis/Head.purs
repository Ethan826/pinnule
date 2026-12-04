-- | The head of a noun phrase in JSON v2 (P2-T01 ruling 1, P2-T05 ruling
-- | 1): `{ "noun": "Love" }`, `{ "pronoun": "She" }`, or a name,
-- | `{ "name": ["St.", "Paul"] }`, a non-empty array of words, each
-- | not empty and holding no whitespace of any kind Unicode names, a thin
-- | space included (review F4); a name of no words and each word that is
-- | not one are refused at their paths.
module Format.Analysis.Head (headDecoder) where

import Data.Array.NonEmpty as NonEmptyArray
import Data.Tuple (Tuple(..))
import Domain.Grammar.Head (Head)
import Domain.Grammar.Head as Head
import Domain.Grammar.Word (mkNameWord)
import Format.Json
  ( Decoder
  , keyedOf
  , mapDecoder
  , nonEmptyArrayOf
  , refined
  , string
  )

-- | What a name with no words lacks.
nameExpected ∷ String
nameExpected = "at least one word"

-- | What each word of a name must be.
wordExpected ∷ String
wordExpected = "a word: not empty, with no whitespace"

headDecoder ∷ Decoder Head
headDecoder = keyedOf
  ( NonEmptyArray.cons' (Tuple "noun" (mapDecoder Head.Noun string))
      [ Tuple "pronoun" (mapDecoder Head.Pronoun string)
      , Tuple "name" (mapDecoder Head.Name nameWords)
      ]
  )
  []
  where
  nameWords =
    nonEmptyArrayOf nameExpected (refined wordExpected mkNameWord string)
