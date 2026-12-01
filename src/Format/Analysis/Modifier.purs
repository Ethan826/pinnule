-- | The modifiers of a noun and of a verb in JSON v2 (P2-T01 rulings 1
-- | and 3, P2-T02 ruling 1). A modifier is a one-key object whose key is
-- | its category, accepted only where the grammar allows it. Under
-- | `adjective` and `adverb` the word may be a string, the short form for
-- | a word nothing modifies, or an object of the word and the adverbs that
-- | modify it, `{ "word": "quietly", "modifiers": [{ "adverb": "very" }] }`,
-- | nested up to 32 levels deep. Under `article` and `noun` an object is
-- | not supported yet.
module Format.Analysis.Modifier
  ( nounModifier
  , verbModifier
  , listField
  ) where

import Prelude

import Data.Argonaut.Core (Json, isObject)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (fromMaybe)
import Data.Tuple (Tuple(..))
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , NounModifier
  , VerbModifier
  )
import Domain.Grammar.Modifier as Modifier
import Format.Analysis.Later (laterAt, laterKeys)
import Format.Json
  ( Decoded
  , Decoder
  , Fields
  , Path
  , arrayOf
  , expecting
  , field
  , keyedOf
  , mapDecoder
  , objectOf
  , optionalField
  , refuseAt
  , string
  )

-- | A word and the adverbs that modify it, as both phrases hold them.
type Modified = { word ∷ String, modifiers ∷ Array AdverbPhrase }

-- | What a word that may carry modifiers is written as.
wordExpected ∷ String
wordExpected = "a string or an object"

-- | The fields of a word written as an object.
wordFields ∷ Array String
wordFields = [ "word", "modifiers" ]

-- | The one category that modifies an adjective or an adverb.
adverbKey ∷ String
adverbKey = "adverb"

-- | What a modifier of an adjective or an adverb is expected to be, as
-- | `keyedOf` words it for `adverbKey`.
adverbExpected ∷ String
adverbExpected = "one key: " <> show adverbKey

-- | The most levels of adverbs that may nest below a noun's or a verb's
-- | modifier. Decoding refuses a deeper one unread, with a failure at its
-- | path, so that it never recurses without bound (P2-T02 review round 1,
-- | F6: a chain 500 deep overflowed the stack).
deepestNesting ∷ Int
deepestNesting = 32

-- | What a modifier nested too deep is refused as.
nestingExpected ∷ String
nestingExpected = "modifiers nested at most " <> show deepestNesting <> " deep"

nestingFound ∷ String
nestingFound = "nested deeper than " <> show deepestNesting

nounModifier ∷ Decoder NounModifier
nounModifier = keyedOf
  ( NonEmptyArray.cons' (Tuple "article" article)
      [ Tuple "adjective" adjective, Tuple "noun" attributiveNoun ]
  )
  (laterKeys [ "possessive", "phrase", "coordinated" ])
  where
  article = mapDecoder Modifier.Article oneWord
  adjective = mapDecoder Modifier.Adjective (modifiedWord AdjectivePhrase 0)
  attributiveNoun = mapDecoder Modifier.AttributiveNoun oneWord

verbModifier ∷ Decoder VerbModifier
verbModifier = keyedOf (NonEmptyArray.singleton (Tuple adverbKey adverb))
  (laterKeys [ "phrase", "coordinated" ])
  where
  adverb = mapDecoder Modifier.Adverb adverbPhrase

-- | An adverb and, up to `deepestNesting` levels deep, the adverbs that
-- | modify it.
adverbPhrase ∷ Decoder AdverbPhrase
adverbPhrase = modifiedWord AdverbPhrase 0

-- | A word that nothing may modify in this tranche: a string, and an
-- | object, the later form, not supported yet.
oneWord ∷ Decoder String
oneWord = string { decode = decode }
  where
  decode path json
    | isObject json = laterAt path json
    | otherwise = string.decode path json

-- | A list that may be left out, empty or null, each meaning none.
listField ∷ ∀ a. String → Decoder a → Fields → Decoded (Array a)
listField name item fields =
  fromMaybe [] <$> optionalField name (arrayOf item) fields

-- | A modifier of an adjective or an adverb `depth` levels below the
-- | noun's or verb's modifier, at a path: an adverb, and nothing else, or,
-- | deeper than `deepestNesting`, refused unread. It and `modifiedWord`
-- | call each other; both take their arguments, so the recursion is
-- | between functions, which purs allows.
adverbModifierAt ∷ Int → Path → Json → Decoded AdverbPhrase
adverbModifierAt depth path json =
  if depth > deepestNesting then tooDeep else keyed.decode path json
  where
  tooDeep = refuseAt path nestingExpected nestingFound
  keyed = keyedOf (NonEmptyArray.singleton adverb) []
  adverb = Tuple adverbKey (modifiedWord AdverbPhrase depth)

-- | A word that may carry modifiers, `depth` levels below the noun's or
-- | verb's modifier: a string, with none, or an object of the word and
-- | its adverbs; anything else is refused as neither.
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
    modifiers ← listField "modifiers" adverbModifier fields
    in build { word, modifiers }
  adverbModifier = { expected: adverbExpected, decode: oneLevelDeeper }
  oneLevelDeeper = adverbModifierAt (depth + 1)
