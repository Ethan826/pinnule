-- | The result of decoding with every failure kept (T04 ruling 1), and
-- | the paths failures name. `Decoded` is the validation applicative
-- | (McBride and Paterson, "Applicative programming with effects", JFP
-- | 18(1), 2008, section 4): combining two results keeps the failures of
-- | both, the first's first. It has no `Bind`, which could not keep them.
module Format.Json.Decoded
  ( DecodeFailure
  , Decoded
  , Decoder
  , Path
  , refusal
  , refuseAt
  , mismatch
  , decodedEither
  , andThen
  , expecting
  , rootPath
  , atField
  , atIndex
  , pathText
  , foundOf
  ) where

import Prelude

import Data.Argonaut.Core (Json, caseJson, fromString, stringify)
import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), either)
import Data.Maybe (maybe)
import Data.Number.Format (toString)
import Data.String.CodeUnits as CodeUnits

-- | Where a failure is, as `alternatives[0].subject.head.category` (the
-- | document itself is the empty path), what was expected there and what
-- | was found: a value written as JSON, "an array", "an object", or
-- | "nothing" for a missing field.
type DecodeFailure = { path ∷ String, expected ∷ String, found ∷ String }

-- | A decoded value, or every failure met on the way to it.
newtype Decoded a = Decoded (Either (NonEmptyArray DecodeFailure) a)

derive instance Eq a ⇒ Eq (Decoded a)

instance Show a ⇒ Show (Decoded a) where
  show (Decoded result) = "(Decoded " <> show result <> ")"

instance Functor Decoded where
  map change (Decoded result) = Decoded (map change result)

-- | Two failures keep both; otherwise as `Either`.
instance Apply Decoded where
  apply (Decoded functions) (Decoded values) =
    Decoded (lmap keepBoth functions >>= appliedTo)
    where
    keepBoth early = bothFailures early values
    appliedTo function = map function values

instance Applicative Decoded where
  pure value = Decoded (Right value)

-- | What a decoder expects, and how it decodes a value found at a path.
type Decoder a = { expected ∷ String, decode ∷ Path → Json → Decoded a }

-- | The steps from the document to a value: field names and indices.
newtype Path = Path (Array Step)

data Step = Field String | Index Int

rootPath ∷ Path
rootPath = Path []

refusal ∷ ∀ a. DecodeFailure → Decoded a
refusal failure = Decoded (Left (NonEmptyArray.singleton failure))

-- | The failure at a path: what was expected and what was found.
refuseAt ∷ ∀ a. Path → String → String → Decoded a
refuseAt path expected found =
  refusal { path: pathText path, expected, found }

decodedEither ∷ ∀ a. Decoded a → Either (NonEmptyArray DecodeFailure) a
decodedEither (Decoded result) = result

-- | The value checked further, once it has decoded: a failure before the
-- | check is kept as it is, and the check is not run. This is the
-- | `bindValidation` of Haskell's `validation` package; it is a named
-- | function, not `Bind`, so `<*>` keeps every failure.
andThen ∷ ∀ a b. (a → Decoded b) → Decoded a → Decoded b
andThen check (Decoded result) = either (Decoded <<< Left) check result

-- | The value at a path refused as not `expected`, naming what it is.
mismatch ∷ ∀ a. String → Path → Json → Decoded a
mismatch expected path json = refuseAt path expected (foundOf json)

-- | The result with each failure at the path itself said to expect
-- | `expected` instead; failures further in keep their own.
expecting ∷ ∀ a. String → Path → Decoded a → Decoded a
expecting expected path (Decoded result) =
  Decoded (lmap (map relabel) result)
  where
  here = pathText path
  relabel failure
    | failure.path == here = failure { expected = expected }
    | otherwise = failure

atField ∷ String → Path → Path
atField name (Path steps) = Path (Array.snoc steps (Field name))

atIndex ∷ Int → Path → Path
atIndex index (Path steps) = Path (Array.snoc steps (Index index))

-- | Field names joined by full stops, each index in brackets after its
-- | array's name, as jq writes a path. A field whose name is not an
-- | identifier (a letter or "_", then letters, digits or "_") is written
-- | in brackets as a JSON string, escaped, so that no two paths are
-- | written alike and a path stays on one line: `subject["head.category"]`,
-- | `[""]`, `["a\nb"]`.
pathText ∷ Path → String
pathText (Path steps) = Array.foldl stepText "" steps
  where
  stepText written step = case step of
    Field name → fieldText written name
    Index index → indexText written index

-- | A value as a failure names what was found.
foundOf ∷ Json → String
foundOf json = caseJson (const "null") show toString show (const "an array")
  (const "an object")
  json

failuresOf ∷ ∀ a. Either (NonEmptyArray DecodeFailure) a → Array DecodeFailure
failuresOf result = case result of
  Left failures → NonEmptyArray.toArray failures
  Right _ → []

fieldText ∷ String → String → String
fieldText written name
  | not (isIdentifier name) = bracketed written name
  | written == "" = name
  | otherwise = written <> "." <> name

-- | The path, then the name in brackets as a JSON string.
bracketed ∷ String → String → String
bracketed written name = written <> "[" <> quoted name <> "]"

-- | A letter or "_", then letters, digits or "_", all ASCII.
isIdentifier ∷ String → Boolean
isIdentifier name = maybe false identifierParts (CodeUnits.uncons name)
  where
  identifierParts { head, tail } = startsIdentifier head
    && Array.all continuesIdentifier (CodeUnits.toCharArray tail)

startsIdentifier ∷ Char → Boolean
startsIdentifier character = isAsciiLetter character || character == '_'

continuesIdentifier ∷ Char → Boolean
continuesIdentifier character =
  startsIdentifier character || between '0' '9' character

isAsciiLetter ∷ Char → Boolean
isAsciiLetter character =
  between 'a' 'z' character || between 'A' 'Z' character

-- | The name as a JSON string: quoted, with quotation marks, backslashes
-- | and control characters escaped (RFC 8259, section 7).
quoted ∷ String → String
quoted name = stringify (fromString name)

indexText ∷ String → Int → String
indexText written index = written <> "[" <> show index <> "]"

-- | The first result's failures, then the second's.
bothFailures
  ∷ ∀ a
  . NonEmptyArray DecodeFailure
  → Either (NonEmptyArray DecodeFailure) a
  → NonEmptyArray DecodeFailure
bothFailures early later =
  NonEmptyArray.appendArray early (failuresOf later)
