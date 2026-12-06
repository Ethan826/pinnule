-- | A skill run's `run.json` and `reasons.json` (P2-T08 rulings 4 and
-- | 5), each decoded with every failure kept at its path.
-- |
-- | Of `run.json` only `models` and `groups` are read, and every other
-- | field is kept as the run's metadata, unread: `models` is a nonempty
-- | list of distinct names, `groups` a nonempty object from each id to
-- | its group, `in-skill`, `corpus` or `held-out`; a model name and an id
-- | are each one path component, since each names a file or a directory.
-- | `reasons.json` is an object from `"<model>/<id>"` to one line of
-- | text, not blank; which keys name a record is the report's to say.
module Format.SkillRun
  ( Group(..)
  , Manifest
  , groupNames
  , groupName
  , decodeManifest
  , decodeReasons
  , isPathComponent
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Foldable (traverse_)
import Data.Maybe (Maybe(..))
import Data.String (Pattern(..), contains, trim)
import Data.Tuple (Tuple(..))
import Format.Json
  ( DecodeFailure
  , Decoded
  , Decoder
  , Fields
  , Path
  , andThen
  , atField
  , atIndex
  , atLeastOne
  , decodeText
  , entriesOf
  , field
  , nonEmptyArrayOf
  , objectWith
  , oneOf
  , refined
  , refuseAt
  , string
  )

-- | Which sentences a record belongs to, as the harness computed it from
-- | the skill files it sent (ruling 4).
data Group
  -- | A corpus sentence that a skill file writes character for character.
  = InSkill
  -- | A corpus sentence that no skill file writes.
  | Corpus
  -- | A sentence of the held-out set.
  | HeldOut

derive instance Eq Group
derive instance Ord Group

instance Show Group where
  show group = case group of
    InSkill → "InSkill"
    Corpus → "Corpus"
    HeldOut → "HeldOut"

-- | What the report reads of `run.json`: the models in order and each
-- | id's group, in the order written.
type Manifest =
  { models ∷ NonEmptyArray String
  , groups ∷ NonEmptyArray (Tuple String Group)
  }

-- | Every group with its name, in the order the report counts them.
groupNames ∷ NonEmptyArray (Tuple String Group)
groupNames = NonEmptyArray.cons' (Tuple "in-skill" InSkill)
  [ Tuple "corpus" Corpus, Tuple "held-out" HeldOut ]

-- | What breaks a line: a line feed, a carriage return, a next line, and
-- | Unicode's line and paragraph separators (P2-T08 review 2, F5).
lineBreaks ∷ Array String
lineBreaks = [ "\n", "\r", "\x0085", "\x2028", "\x2029" ]

-- | An object with `models` and `groups`, its other fields unread.
manifest ∷ Decoder Manifest
manifest = objectWith unread fieldsOf
  where
  unread _ _ _ = pure unit
  fieldsOf fields = ado
    models ← modelsField fields
    groups ← field "groups" groupsDecoder fields
    in { models, groups }

-- | One id or more, each one path component, with its group.
groupsDecoder ∷ Decoder (NonEmptyArray (Tuple String Group))
groupsDecoder = atLeastOne "at least one id"
  (entriesOf "an id: one path component" component (oneOf groupNames))

-- | One line of text, not blank.
reason ∷ Decoder String
reason = refined "one line of text, not blank" oneLine string

-- | The group's name as `run.json` and the report write it.
groupName ∷ Group → String
groupName group = case group of
  InSkill → "in-skill"
  Corpus → "corpus"
  HeldOut → "held-out"

-- | `run.json`'s models and groups, or every failure.
decodeManifest ∷ String → Either (NonEmptyArray DecodeFailure) Manifest
decodeManifest = decodeText manifest

-- | `reasons.json`'s reasons by key, in the order written, or every
-- | failure.
decodeReasons
  ∷ String → Either (NonEmptyArray DecodeFailure) (Array (Tuple String String))
decodeReasons = decodeText (entriesOf "a key" Just reason)

-- | Not empty, holding no `/`, and neither `.` nor `..`.
isPathComponent ∷ String → Boolean
isPathComponent text = text /= "" && text /= "." && text /= ".."
  && not (contains (Pattern "/") text)

-- | The models, each one path component, none named twice.
modelsField ∷ Fields → Decoded (NonEmptyArray String)
modelsField fields = andThen (distinct (atField "models" fields.path))
  (field "models" (nonEmptyArrayOf "at least one model" modelName) fields)
  where
  modelName = refined "a model name: one path component" component string

-- | The names, or each one named before, refused at its index.
distinct ∷ Path → NonEmptyArray String → Decoded (NonEmptyArray String)
distinct path names = names <$ traverse_ refusedAt repeated
  where
  listed = NonEmptyArray.toArray names
  repeated = Array.filter isRepeat (Array.mapWithIndex Tuple listed)
  isRepeat (Tuple index name) = Array.elem name (Array.take index listed)
  refusedAt (Tuple index name) =
    refuseAt (atIndex index path) "a model not named before" (show name)

-- | The text, if it is one line and not blank.
oneLine ∷ String → Maybe String
oneLine text
  | trim text == "" = Nothing
  | Array.any (holdsIn text) lineBreaks = Nothing
  | otherwise = Just text

-- | Whether the text holds the line break.
holdsIn ∷ String → String → Boolean
holdsIn text lineBreak = contains (Pattern lineBreak) text

-- | The text, if it is one path component.
component ∷ String → Maybe String
component text
  | isPathComponent text = Just text
  | otherwise = Nothing
