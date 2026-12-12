-- | A word in JSON v2 that may carry adverbs (P2-T01 rulings 1 and 3,
-- | P2-T02 ruling 1, P2-T03 ruling 1). Under `adjective`, `adverb` and a
-- | phrase's `preposition` the word may be a string, the short form for a
-- | word nothing modifies, or an object of the word and the adverbs that
-- | modify it, `{ "word": "quietly", "modifiers": [{ "adverb": "very" }]
-- | }`. Under `article` and `noun` an object is not supported yet. Every
-- | decoder here takes how many levels below a subject's, an object's or a
-- | verb's modifier it stands, and refuses a modifier deeper than
-- | `deepestNesting` unread (`Format.Analysis.Nominal` counts the levels
-- | of phrases).
module Format.Analysis.Modifier
  ( modifiedWord
  , adverbModifier
  , oneWord
  , listField
  , indexedListField
  , tooDeepAt
  ) where

import Prelude

import Data.Argonaut.Core (Json, caseJsonArray, isObject)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (fromMaybe)
import Data.TraversableWithIndex (traverseWithIndex)
import Data.Tuple (Tuple(..))
import Domain.Grammar.Modifier (AdverbPhrase(..))
import Domain.Grammar.RelativeWording (relativeWordHere)
import Format.Analysis.Later (laterAt, refusedAs)
import Format.Analysis.Relative (relativeKey)
import Format.Json
  ( Decoded
  , Decoder
  , Fields
  , Path
  , arrayOf
  , atIndex
  , expecting
  , field
  , keyedOf
  , mismatch
  , objectOf
  , optionalField
  , refuseAt
  , string
  )

-- | A word and the adverbs that modify it, as every modified word holds
-- | them.
type Modified = { word ∷ String, modifiers ∷ Array AdverbPhrase }

-- | What a word that may carry modifiers is written as.
wordExpected ∷ String
wordExpected = "a string or an object"

-- | What a list is written as.
arrayExpected ∷ String
arrayExpected = "an array"

-- | The fields of a word written as an object.
wordFields ∷ Array String
wordFields = [ "word", "modifiers" ]

-- | The one category that modifies an adjective, an adverb, a preposition
-- | or a whole phrase.
adverbKey ∷ String
adverbKey = "adverb"

-- | What a modifier of an adjective or an adverb is expected to be, as
-- | `keyedOf` words it for `adverbKey`.
adverbExpected ∷ String
adverbExpected = "one key: " <> show adverbKey

-- | The most levels that may nest below a subject's, an object's or a
-- | verb's modifier. Decoding refuses a deeper one unread, with a failure
-- | at its path, so that it never recurses without bound (P2-T02 review
-- | round 1, F6: a chain 500 deep overflowed the stack).
deepestNesting ∷ Int
deepestNesting = 32

-- | What a modifier nested too deep is refused as.
nestingExpected ∷ String
nestingExpected = "modifiers nested at most " <> show deepestNesting <> " deep"

nestingFound ∷ String
nestingFound = "nested deeper than " <> show deepestNesting

-- | A word that nothing may modify in this tranche: a string, and an
-- | object, the later form, not supported yet.
oneWord ∷ Decoder String
oneWord = string { decode = decode }
  where
  decode path json
    | isObject json = laterAt path json
    | otherwise = string.decode path json

-- | A modifier of a word or a phrase, `depth` levels down: an adverb, and
-- | nothing else.
adverbModifier ∷ Int → Decoder AdverbPhrase
adverbModifier depth = { expected: adverbExpected, decode }
  where
  decode = adverbModifierAt depth

-- | A list that may be left out, empty or null, each meaning none.
listField ∷ ∀ a. String → Decoder a → Fields → Decoded (Array a)
listField name item fields =
  fromMaybe [] <$> optionalField name (arrayOf item) fields

-- | A list as `listField` reads one, each item by the decoder its index
-- | chooses.
indexedListField
  ∷ ∀ a. String → (Int → Decoder a) → Fields → Decoded (Array a)
indexedListField name itemAt fields =
  fromMaybe [] <$> optionalField name list fields
  where
  list = { expected: arrayExpected, decode }
  decode path json = caseJsonArray (mismatch arrayExpected path json)
    (traverseWithIndex (decodedAt path))
    json
  decodedAt path index item = (itemAt index).decode (atIndex index path) item

-- | The value decoded at `depth` levels down, or, deeper than
-- | `deepestNesting`, refused unread at its path.
tooDeepAt ∷ ∀ a. Int → Decoder a → Path → Json → Decoded a
tooDeepAt depth decoder path json
  | depth > deepestNesting = refuseAt path nestingExpected nestingFound
  | otherwise = decoder.decode path json

-- | A word that may carry modifiers, `depth` levels down: a string, with
-- | none, or an object of the word and its adverbs, one level further
-- | down; anything else is refused as neither.
modifiedWord ∷ ∀ a. (Modified → a) → Int → Decoder a
modifiedWord build depth = { expected: wordExpected, decode }
  where
  decode path json
    | isObject json = wordObjectAt path json
    | otherwise = expecting wordExpected path (plainAt path json)
  wordObjectAt path json = (objectOf wordFields fieldsOf).decode path json
  plainAt path json = plain <$> string.decode path json
  plain word = build { word, modifiers: [] }
  fieldsOf fields = ado
    word ← field "word" string fields
    modifiers ← listField "modifiers" (adverbModifier (depth + 1)) fields
    in build { word, modifiers }

-- | A modifier of a word or a phrase `depth` levels down, at a path: an
-- | adverb, and nothing else, or, too deep, refused unread; a relative
-- | word there is not drawn yet (P3-T02c ruling 3). It and `modifiedWord`
-- | call each other; both take their arguments, so the recursion is
-- | between functions, which purs allows.
adverbModifierAt ∷ Int → Path → Json → Decoded AdverbPhrase
adverbModifierAt depth path json = tooDeepAt depth keyed path json
  where
  keyed = keyedOf (NonEmptyArray.singleton adverb)
    [ Tuple relativeKey (refusedAs relativeWordHere) ]
  adverb = Tuple adverbKey (modifiedWord AdverbPhrase depth)
