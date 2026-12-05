-- | One sentence of CoNLL-U, decoded (P2-T06 ruling 1), as the Universal
-- | Dependencies "CoNLL-U Format" specification writes it: comment lines,
-- | of which exactly one is `# text`; word rows of ten tab-separated
-- | fields; range rows (`1-2`); and empty nodes (`3.1`). A byte-order
-- | mark, Windows line endings and blank lines after the sentence are
-- | read as if absent, and the end of input ends the sentence.
-- |
-- | It reads ID, FORM, UPOS, HEAD and DEPREL, and `SpaceAfter=No` in MISC,
-- | and keeps the other fields as written. It fails, naming each fault's
-- | physical line and field, or line 0 for the document: a row's count of
-- | fields, an empty field, an ID that does not read or stands out of
-- | place, a range covering a missing word, a HEAD that names no word or
-- | its own, a second or missing `# text`, a second sentence; and, once
-- | the rows read, no root, a cycle, or a word the root does not reach.
-- | Mapping the tree onto the grammar is `Features.FromDependencies`.
module Format.Conllu
  ( ConlluErrors
  , module Format.Conllu.Failure
  , decodeConllu
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import Data.Variant (Variant, inj)
import Domain.Dependencies (Dependencies)
import Format.Conllu.Failure
  ( ConlluFailure
  , Field(..)
  , failureAt
  , fieldName
  )
import Format.Conllu.Lines (Line, sentenceLines, textOf)
import Format.Conllu.Order (headFailures, headOf, orderFailures)
import Format.Conllu.Rows (ConlluRow, readRow, wordIdOf)
import Format.Conllu.Sentence (sentenceOf)
import Format.Conllu.Tree (Headed, treeFailures)
import Type.Proxy (Proxy(..))

type ConlluErrors r = (undecodableConllu ∷ NonEmptyArray ConlluFailure | r)

missingText ∷ String
missingText = "a sentence has one # text comment, the sentence as written"

secondText ∷ String
secondText = "a second # text comment; a sentence has one"

-- | The sentence, or every failure in line order.
decodeConllu ∷ ∀ r. String → Either (Variant (ConlluErrors r)) Dependencies
decodeConllu input = maybe (Right (sentenceOf text rows)) refuse
  (NonEmptyArray.fromArray (Array.sortWith _.line failures))
  where
  lines = sentenceLines input
  read = map readRow lines.rows
  rows = Array.mapMaybe _.row read
  texts = Array.mapMaybe textComment lines.comments
  text = maybe "" _.value (Array.head texts)
  rowFailures = lines.failures <> textFailures texts
    <> Array.concatMap _.failures read
    <> orderFailures rows
    <> headFailures rows
  failures = if Array.null rowFailures then treeOf rows else rowFailures
  refuse found = Left (inj (Proxy ∷ Proxy "undecodableConllu") found)

-- | The tree's failures, once every row reads.
treeOf ∷ Array ConlluRow → Array ConlluFailure
treeOf rows = treeFailures (Array.mapMaybe headed rows)

-- | A word row's line, ID and HEAD; nothing for any other row.
headed ∷ ConlluRow → Maybe Headed
headed row = do
  id ← wordIdOf row.id
  head ← headOf row
  pure { line: row.line, id, head }

-- | None if there is exactly one `# text`; the missing one at line 0, or
-- | each one after the first at its line.
textFailures
  ∷ Array { line ∷ Int, value ∷ String } → Array ConlluFailure
textFailures texts = case Array.uncons texts of
  Nothing → [ failureAt 0 TextField missingText ]
  Just { tail } → map secondAt tail
  where
  secondAt comment = failureAt comment.line TextField secondText

textComment ∷ Line → Maybe { line ∷ Int, value ∷ String }
textComment line = map valueAt (textOf line)
  where
  valueAt value = { line: line.number, value }
