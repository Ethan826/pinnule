-- | A skill run directory against its inventory (P2-T08 ruling 5): it
-- | holds exactly `run.json`, an optional `reasons.json`, `references/`
-- | with `<id>.json` for every id, and for every model a directory with
-- | `<id>.txt` for every id. A missing file, a file where a directory
-- | belongs or the reverse, and anything else anywhere are each an error
-- | naming its path. The directory is given as the entries read from it;
-- | an entry that could not be read, or is neither a regular file nor a
-- | directory, keeps its error, which is named once, as it is, and never
-- | again as missing, of the wrong kind or extra (P2-T08 review 2, F2).
module Program.SkillRun.Inventory
  ( Entry(..)
  , Kind
  , Place
  , runShape
  , shapeErrors
  , fileAt
  , entryName
  , unreadErrors
  , isUnread
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), maybe)
import Data.Tuple (Tuple, fst)
import Format.SkillRun (Group)

-- | A file with its text, a directory with its entries, or what could not
-- | be read with its error, by name.
data Entry
  = File String String
  | Directory String (Array Entry)
  | Unread String String

-- | What a place in the directory must hold: a file, or a directory of
-- | the named places, each required or optional.
data Kind = AFile | ADirectory (Array Place)

type Place = { name ∷ String, required ∷ Boolean, kind ∷ Kind }

-- | The places of a run of these models and ids.
runShape
  ∷ NonEmptyArray String → NonEmptyArray (Tuple String Group) → Array Place
runShape models groups =
  [ required "run.json" AFile
  , { name: "reasons.json", required: false, kind: AFile }
  , required "references" (ADirectory (filesNamed ".json"))
  ]
    <> map modelPlace (NonEmptyArray.toArray models)
  where
  ids = map fst (NonEmptyArray.toArray groups)
  filesNamed extension = map (fileFor extension) ids
  fileFor extension sentence = required (sentence <> extension) AFile
  modelPlace model = required model (ADirectory (filesNamed ".txt"))
  required name kind = { name, required: true, kind }

-- | Every departure of the entries from the places, each named by its
-- | path below the prefix given (which ends in `/`): what is missing or
-- | of the wrong kind, in the places' order, then what is not part of
-- | the run. An entry that could not be read departs from nothing here.
shapeErrors ∷ String → Array Place → Array Entry → Array String
shapeErrors prefix places entries =
  Array.concatMap (placeErrors prefix entries) places
    <> map extraError extras
  where
  extras = Array.filter isExtra entries
  isExtra entry =
    not (isPlace places (entryName entry) || isUnreadEntry entry)
  extraError entry = prefix <> entryName entry <> ": not part of the run"

-- | The text of the file at the path of names, if there is one.
fileAt ∷ Array String → Array Entry → Maybe String
fileAt names entries = case Array.uncons names of
  Nothing → Nothing
  Just { head, tail } → fileUnder head tail entries

entryName ∷ Entry → String
entryName entry = case entry of
  File name _ → name
  Directory name _ → name
  Unread name _ → name

-- | The error of every entry that could not be read, at any depth, in
-- | order.
unreadErrors ∷ Array Entry → Array String
unreadErrors = Array.concatMap errorsOf
  where
  errorsOf entry = case entry of
    File _ _ → []
    Directory _ children → unreadErrors children
    Unread _ error → [ error ]

-- | Whether the entry of the name could not be read.
isUnread ∷ String → Array Entry → Boolean
isUnread name entries = Array.any isIt entries
  where
  isIt entry = isUnreadEntry entry && entryName entry == name

-- | The text of the file at the rest of the names, under the entry of the
-- | name, if there is one.
fileUnder ∷ String → Array String → Array Entry → Maybe String
fileUnder name rest entries = Array.find (named name) entries >>= inside
  where
  inside entry = case entry, Array.null rest of
    File _ text, true → Just text
    Directory _ children, false → fileAt rest children
    _, _ → Nothing

-- | The place's departure: missing, of the wrong kind, or a directory's
-- | own departures.
placeErrors ∷ String → Array Entry → Place → Array String
placeErrors prefix entries place =
  maybe absent present (Array.find (named place.name) entries)
  where
  path = prefix <> place.name
  absent
    | place.required = [ errorAt path "missing" ]
    | otherwise = []
  present entry = kindErrors path place.kind entry

kindErrors ∷ String → Kind → Entry → Array String
kindErrors path kind entry = case kind, entry of
  _, Unread _ _ → []
  AFile, File _ _ → []
  AFile, Directory _ _ →
    [ errorAt path "expected a file, found a directory" ]
  ADirectory places, Directory _ children →
    directoryErrors path places children
  ADirectory _, File _ _ →
    [ errorAt path "expected a directory, found a file" ]

-- | The departures of a directory's entries from its places.
directoryErrors ∷ String → Array Place → Array Entry → Array String
directoryErrors path places children =
  shapeErrors (path <> "/") places children

-- | The problem, named by its path.
errorAt ∷ String → String → String
errorAt path problem = path <> ": " <> problem

isPlace ∷ Array Place → String → Boolean
isPlace places name = Array.any isNamed places
  where
  isNamed place = place.name == name

isUnreadEntry ∷ Entry → Boolean
isUnreadEntry entry = case entry of
  Unread _ _ → true
  _ → false

named ∷ String → Entry → Boolean
named name entry = entryName entry == name
