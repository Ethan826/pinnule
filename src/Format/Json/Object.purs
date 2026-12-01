-- | Decoders of JSON objects that keep every failure (T04 ruling 1): an
-- | object of named fields, which refuses a field it does not know rather
-- | than ignoring it, and an object of exactly one key, which the key
-- | names the meaning of (P2-T01 ruling 1).
module Format.Json.Object
  ( Fields
  , objectOf
  , objectWith
  , knownOnly
  , field
  , keyedOf
  ) where

import Prelude

import Data.Argonaut.Core (Json, caseJsonObject)
import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (lookup, sequence_)
import Data.Maybe (maybe, maybe')
import Data.Tuple (Tuple(..), fst)
import Foreign.Object (Object)
import Foreign.Object as Object
import Format.Json.Decoded
  ( Decoded
  , Decoder
  , Path
  , atField
  , foundOf
  , mismatch
  , refuseAt
  )
import Format.Json.Wording (keysFound, listed)

-- | An object's fields, and where the object is.
type Fields = { path ∷ Path, object ∷ Object Json }

-- | An object of the known fields, built from them; each other field is a
-- | failure after the build's own.
objectOf ∷ ∀ a. Array String → (Fields → Decoded a) → Decoder a
objectOf known = objectWith (knownOnly known)

-- | An object built from its fields, with each field also judged, by its
-- | path, name and value; the judgments' failures come after the build's.
objectWith
  ∷ ∀ a
  . (Path → String → Json → Decoded Unit)
  → (Fields → Decoded a)
  → Decoder a
objectWith judge build = { expected, decode }
  where
  expected = "an object"
  decode path json = caseJsonObject (mismatch expected path json)
    (fieldsAt path)
    json
  fieldsAt path object = const <$> build { path, object }
    <*> sequence_ (Object.toArrayWithKey (judgedAt path) object)
  judgedAt path name value = judge (atField name path) name value

-- | The judgment of `objectOf`: a known field passes, any other is
-- | refused as unknown.
knownOnly ∷ Array String → Path → String → Json → Decoded Unit
knownOnly known path name value
  | Array.elem name known = pure unit
  | otherwise = refuseAt path "no such field" (foundOf value)

-- | A required field, decoded at its own path.
field ∷ ∀ a. String → Decoder a → Fields → Decoded a
field name inner fields = maybe' missing (inner.decode path)
  (Object.lookup name fields.object)
  where
  path = atField name fields.path
  missing _ = refuseAt path inner.expected "nothing"

-- | An object of exactly one key, decoded by the decoder that key names:
-- | one of `choices`, which a failure lists as expected, or of `unlisted`,
-- | which it does not. An object of any other key, or of no key or
-- | several, is refused at its own path.
keyedOf
  ∷ ∀ a
  . NonEmptyArray (Tuple String (Decoder a))
  → Array (Tuple String (Decoder a))
  → Decoder a
keyedOf choices unlisted = { expected, decode }
  where
  expected = "one key: " <> listed (show <<< fst <$> choices)
  decode path json = caseJsonObject (mismatch expected path json)
    (keyedAt path)
    json
  keyedAt path object = case Object.toArrayWithKey Tuple object of
    [ Tuple name value ] → chosenAt path name value
    entries → refuseAt path expected (keysOf entries)
  keysOf entries = keysFound (fst <$> entries)
  chosenAt path name value = maybe
    (refuseAt path expected (keysFound [ name ]))
    (decodedAt (atField name path) value)
    (lookup name (NonEmptyArray.toArray choices <> unlisted))
  decodedAt path value decoder = decoder.decode path value
