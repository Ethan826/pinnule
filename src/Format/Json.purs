-- | Decoders for JSON that keep every failure (T04 ruling 1), each naming
-- | its path and what was expected there. An object decoder refuses a
-- | field it does not know, rather than ignoring it.
module Format.Json
  ( module Format.Json.Decoded
  , Fields
  , decodeText
  , string
  , number
  , wholeNumber
  , refined
  , arrayOf
  , nonEmptyArrayOf
  , nullOr
  , oneOf
  , mapDecoder
  , objectOf
  , field
  , entriesOf
  , atLeastOne
  , fieldsBy
  ) where

import Prelude

import Data.Argonaut.Core
  ( Json
  , caseJsonArray
  , caseJsonNumber
  , caseJsonObject
  , caseJsonString
  , isNull
  )
import Data.Argonaut.Parser (jsonParser)
import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either, either)
import Data.Foldable (lookup, sequence_)
import Data.Int as Int
import Data.Maybe (Maybe(..), maybe, maybe')
import Data.String (joinWith)
import Data.Traversable (sequence)
import Data.TraversableWithIndex (traverseWithIndex)
import Data.Tuple (Tuple(..), fst)
import Foreign.Object (Object)
import Foreign.Object as Object
import Format.Json.Decoded
  ( DecodeFailure
  , Decoded
  , Decoder
  , Path
  , andThen
  , atField
  , atIndex
  , decodedEither
  , expecting
  , foundOf
  , pathText
  , refusal
  , refuseAt
  , rootPath
  )

-- | An object's fields, and where the object is.
type Fields = { path ∷ Path, object ∷ Object Json }

string ∷ Decoder String
string = { expected, decode }
  where
  expected = "a string"
  decode path json = caseJsonString (mismatch expected path json) pure json

-- | Any JSON number, as parsed.
number ∷ Decoder Number
number = { expected, decode }
  where
  expected = "a number"
  decode path json = caseJsonNumber (mismatch expected path json) pure json

-- | A number with no fractional part, within the range of an `Int`.
wholeNumber ∷ Decoder Int
wholeNumber = { expected, decode }
  where
  expected = "a whole number"
  decode path json = caseJsonNumber (mismatch expected path json)
    (maybe (mismatch expected path json) pure <<< Int.fromNumber)
    json

-- | The decoded document, or every failure; text that is not JSON fails
-- | once, at the document.
decodeText
  ∷ ∀ a. Decoder a → String → Either (NonEmptyArray DecodeFailure) a
decodeText decoder text = either unparsable parsed (jsonParser text)
  where
  unparsable message = decodedEither (refuseAt rootPath "JSON" message)
  parsed json = decodedEither (decoder.decode rootPath json)

-- | A decoder of one value narrowed by a check; anything else it meets,
-- | the inner decoder's failure included, is refused as not `expected`.
refined
  ∷ ∀ a b. String → (a → Maybe b) → Decoder a → Decoder b
refined expected check inner = { expected, decode }
  where
  decode path json = either (const (refused path json)) (checked path json)
    (decodedEither (inner.decode path json))
  checked path json value = maybe (refused path json) pure (check value)
  refused path json = mismatch expected path json

arrayOf ∷ ∀ a. Decoder a → Decoder (Array a)
arrayOf item = { expected, decode }
  where
  expected = "an array"
  decode path json = caseJsonArray (mismatch expected path json)
    (traverseWithIndex (itemAt item path))
    json

-- | An array of one item or more; `expected` says what an empty one lacks.
nonEmptyArrayOf ∷ ∀ a. String → Decoder a → Decoder (NonEmptyArray a)
nonEmptyArrayOf expected item = { expected, decode }
  where
  decode path json = caseJsonArray (mismatch expected path json)
    (nonEmpty path)
    json
  nonEmpty path items = maybe (refuseAt path expected "an empty array")
    (traverseWithIndex (itemAt item path))
    (NonEmptyArray.fromArray items)

-- | Null, or the inner value; a value of neither kind is said to expect
-- | both.
nullOr ∷ ∀ a. Decoder a → Decoder (Maybe a)
nullOr inner = { expected, decode }
  where
  expected = inner.expected <> " or null"
  decode path json
    | isNull json = pure Nothing
    | otherwise = expecting expected path (present path json)
  present path json = Just <$> inner.decode path json

-- | One of the named strings, as the value it names.
oneOf ∷ ∀ a. NonEmptyArray (Tuple String a) → Decoder a
oneOf choices = { expected, decode }
  where
  expected = listed (show <<< fst <$> choices)
  decode path json = caseJsonString (mismatch expected path json)
    (chosen path json)
    json
  chosen path json name =
    maybe (mismatch expected path json) pure (lookup name choices)

mapDecoder ∷ ∀ a b. (a → b) → Decoder a → Decoder b
mapDecoder change inner = inner { decode = decode }
  where
  decode path json = change <$> inner.decode path json

-- | An object of the known fields, built from them; each other field is a
-- | failure after the build's own.
objectOf ∷ ∀ a. Array String → (Fields → Decoded a) → Decoder a
objectOf known build = { expected, decode }
  where
  expected = "an object"
  decode path json = caseJsonObject (mismatch expected path json)
    (fieldsAt path)
    json
  fieldsAt path object = const <$> build { path, object }
    <*> sequence_ (Object.toArrayWithKey (unknownAt path) object)
  unknownAt path name value
    | Array.elem name known = pure unit
    | otherwise = unknownField (atField name path) value

-- | A required field, decoded at its own path.
field ∷ ∀ a. String → Decoder a → Fields → Decoded a
field name inner fields = maybe' missing (inner.decode path)
  (Object.lookup name fields.object)
  where
  path = atField name fields.path
  missing _ = refuseAt path inner.expected "nothing"

-- | Every field of an object, its name read as a key; `keyExpected` says
-- | what a name that is no key should have been.
entriesOf
  ∷ ∀ k v
  . String
  → (String → Maybe k)
  → Decoder v
  → Decoder (Array (Tuple k v))
entriesOf keyExpected keyOf value = { expected, decode }
  where
  expected = "an object"
  decode path json = caseJsonObject (mismatch expected path json)
    (sequence <<< Object.toArrayWithKey (entryAt path))
    json
  entryAt path name json = Tuple <$> keyAt (atField name path) name
    <*> value.decode (atField name path) json
  keyAt path name = maybe (refuseAt path keyExpected (show name)) pure
    (keyOf name)

-- | An object's entries, one or more: the failures within it are its own,
-- | and an object with none is refused at its own path as not `expected`.
atLeastOne
  ∷ ∀ a. String → Decoder (Array a) → Decoder (NonEmptyArray a)
atLeastOne expected inner = { expected, decode }
  where
  decode path json = expecting expected path
    (andThen (nonEmpty path) (inner.decode path json))
  nonEmpty path items = maybe (refuseAt path expected "an empty object")
    pure
    (NonEmptyArray.fromArray items)

-- | Every field of an object, each decoded by the decoder its name
-- | chooses, at its own path.
fieldsBy ∷ ∀ a. (String → Decoder a) → Decoder (Array a)
fieldsBy decoderFor = { expected, decode }
  where
  expected = "an object"
  decode path json = caseJsonObject (mismatch expected path json)
    (sequence <<< Object.toArrayWithKey (fieldAt path))
    json
  fieldAt path name json = (decoderFor name).decode (atField name path) json

unknownField ∷ Path → Json → Decoded Unit
unknownField path value = refuseAt path "no such field" (foundOf value)

itemAt ∷ ∀ a. Decoder a → Path → Int → Json → Decoded a
itemAt item path index json = item.decode (atIndex index path) json

mismatch ∷ ∀ a. String → Path → Json → Decoded a
mismatch expected path json = refuseAt path expected (foundOf json)

-- | Choices written as `a`, `a or b`, or `a, b or c`.
listed ∷ NonEmptyArray String → String
listed choices = case NonEmptyArray.init choices of
  [] → NonEmptyArray.last choices
  earlier → orList earlier (NonEmptyArray.last choices)

orList ∷ Array String → String → String
orList earlier last = joinWith ", " earlier <> " or " <> last
