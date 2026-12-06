-- | A skill run's files checked against its manifest (P2-T08 rulings 4
-- | and 5): `run.json` decoded, the directory against its inventory
-- | (`Program.SkillRun.Inventory`), each reference decoded and
-- | `reasons.json` decoded, every error found named by its path. Each
-- | check runs whenever its inputs could be read, so independent errors
-- | are named together (P2-T08 review 2, F2): a missing reply does not
-- | hide a reference that does not decode or a blank reason.
module Program.SkillRun.Checks
  ( Checks
  , Found
  , manifestOf
  , unmanifested
  , checksOf
  , foundIn
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (bimap, lmap)
import Data.Either (Either(..), either, note)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.Tuple (Tuple(..), fst)
import Domain.Grammar (Analysis)
import Format.Analysis (decodeAnalysis)
import Format.SkillRun (Manifest, decodeManifest, decodeReasons)
import Program.Messages (decodeLine, decodingLines)
import Program.SkillRun.Inventory
  ( Entry
  , fileAt
  , isUnread
  , runShape
  , shapeErrors
  , unreadErrors
  )

-- | The run's files read against its manifest: the departures from the
-- | inventory, each reference's failures and the reasons' failures,
-- | together; and what was decoded.
type Checks =
  { errors ∷ Array String
  , references ∷ Array (Either (Array String) (Tuple String Analysis))
  , reasons ∷ Either (Array String) (Array (Tuple String String))
  , entries ∷ Array Entry
  }

-- | The files the records are read from, all present and decoded.
type Found =
  { references ∷ Array (Tuple String Analysis)
  , replies ∷ Array Entry
  , reasons ∷ Array (Tuple String String)
  }

manifestName ∷ String
manifestName = "run.json"

reasonsName ∷ String
reasonsName = "reasons.json"

-- | `run.json`, read and decoded, or why not; none if it could not be
-- | read, since that error is already named. The prefix ends in `/`.
manifestOf ∷ String → Array Entry → Either (Array String) Manifest
manifestOf prefix entries
  | isUnread manifestName entries = Left []
  | otherwise = decodedManifest prefix entries

-- | A run without a manifest that decodes: what could not be read, the
-- | manifest's failures and the reasons' failures, all of which need no
-- | manifest. Where the manifest could not be read its own error is
-- | among the first; the last line is for a run where none is, which
-- | reading never gives.
unmanifested
  ∷ ∀ a. String → Array Entry → Array String → Either (NonEmptyArray String) a
unmanifested prefix entries errors = Left
  ( fromMaybe (NonEmptyArray.singleton unreadable)
      ( NonEmptyArray.fromArray
          ( unreadErrors entries <> errors <> errorsOf
              (reasonsOf prefix entries)
          )
      )
  )
  where
  unreadable = prefix <> manifestName <> ": could not be read"

-- | Every check of the run's files against the manifest, each run on
-- | what could be read.
checksOf ∷ String → Manifest → Array Entry → Checks
checksOf prefix manifest entries =
  { errors:
      unreadErrors entries
        <> shapeErrors prefix (runShape manifest.models manifest.groups)
          entries
        <> Array.concatMap errorsOf references
        <> errorsOf reasons
  , references
  , reasons
  , entries
  }
  where
  references = referencesOf prefix manifest entries
  reasons = reasonsOf prefix entries

-- | What was decoded; used only once the checks found no error, so every
-- | reference is there and decodes.
foundIn ∷ Checks → Found
foundIn checks =
  { references: Array.mapMaybe (either (const Nothing) Just) checks.references
  , replies: checks.entries
  , reasons: either (const []) identity checks.reasons
  }

-- | `run.json` decoded, or its failures, or that it is missing.
decodedManifest ∷ String → Array Entry → Either (Array String) Manifest
decodedManifest prefix entries = do
  text ← note [ path <> ": missing" ] (fileAt [ manifestName ] entries)
  lmap (failuresAt path) (decodeManifest text)
  where
  path = prefix <> manifestName

-- | Each reference that is there, decoded or with its failures.
referencesOf
  ∷ String
  → Manifest
  → Array Entry
  → Array (Either (Array String) (Tuple String Analysis))
referencesOf prefix manifest entries =
  Array.mapMaybe (referenceOf prefix entries) ids
  where
  ids = map fst (NonEmptyArray.toArray manifest.groups)

-- | The id's reference decoded, or its decoder's lines at its path; none
-- | if it is not there, which the inventory names.
referenceOf
  ∷ String
  → Array Entry
  → String
  → Maybe (Either (Array String) (Tuple String Analysis))
referenceOf prefix entries sentence =
  decoded <$> fileAt [ "references", name ] entries
  where
  name = sentence <> ".json"
  decoded text = bimap linesAt (Tuple sentence) (decodeAnalysis text)
  path = prefix <> "references/" <> name
  linesAt failure = map at (decodingLines failure)
  at line = path <> ": " <> line

-- | The reasons, none if there is no `reasons.json`, or its failures.
reasonsOf
  ∷ String → Array Entry → Either (Array String) (Array (Tuple String String))
reasonsOf prefix entries =
  maybe (Right []) decoded (fileAt [ reasonsName ] entries)
  where
  decoded text = lmap (failuresAt (prefix <> reasonsName)) (decodeReasons text)

-- | Each decoding failure, at the file's path.
failuresAt
  ∷ String
  → NonEmptyArray { path ∷ String, expected ∷ String, found ∷ String }
  → Array String
failuresAt path failures = map at (NonEmptyArray.toArray failures)
  where
  at failure = path <> ": " <> decodeLine failure

-- | The errors of a result; none if it holds a value.
errorsOf ∷ ∀ a. Either (Array String) a → Array String
errorsOf = either identity (const [])
