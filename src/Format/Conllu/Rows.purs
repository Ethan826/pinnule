-- | One row of a CoNLL-U sentence (the CoNLL-U Format specification):
-- | ten fields separated by tabs, none of them empty (`_` is a value),
-- | and an ID that is a word's number (`3`), a range of words (`1-2`,
-- | the first below the last) or an empty node (`3.1`). Every failure of
-- | the row is named at its line and field. A row whose ID reads is kept
-- | for the order of IDs even when another field fails, so one fault is
-- | reported once.
module Format.Conllu.Rows
  ( ConlluRow
  , RowId(..)
  , ReadRow
  , readRow
  , field
  , natural
  , wordIdOf
  ) where

import Prelude

import Data.Array as Array
import Data.Int as Int
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.String (Pattern(..), split)
import Data.String.CodeUnits (toCharArray)
import Domain.Dependencies
  ( EmptyPosition
  , WordId
  , mkEmptyPosition
  , mkWordId
  )
import Format.Conllu.Failure
  ( ConlluFailure
  , Field(..)
  , columns
  , failureAt
  , fieldName
  )
import Format.Conllu.Lines (Line)

-- | What a row's ID says it is.
data RowId
  = WordRow WordId
  | RangeRow WordId WordId
  | EmptyRow EmptyPosition

derive instance Eq RowId

-- | A row whose ID reads: its line, its ID, its fields, and whether every
-- | field is there and filled.
type ConlluRow =
  { line ∷ Int, id ∷ RowId, fields ∷ Array String, complete ∷ Boolean }

-- | The row, if its ID reads, and its failures.
type ReadRow = { row ∷ Maybe ConlluRow, failures ∷ Array ConlluFailure }

-- | How many fields a row has.
fieldCount ∷ Int
fieldCount = 10

idProblem ∷ String
idProblem = "an ID is a word's number (3), a range (1-2) or an empty node (3.1)"

-- | The row's fields and ID, or why they fail.
readRow ∷ Line → ReadRow
readRow line =
  { row: map rowWith id
  , failures: countFailures line.number fields <> idFailure <> emptyFailures
  }
  where
  fields = split (Pattern "\t") line.text
  emptyFailures = emptyFailuresOf line.number fields
  id = idOf (fromMaybe "" (Array.head fields))
  idFailure = maybe [ failureAt line.number IdField idProblem ] (const []) id
  rowWith rowId = { line: line.number, id: rowId, fields, complete }
  complete = Array.length fields == fieldCount && Array.null emptyFailures

-- | The field at the column, empty if the row lacks it.
field ∷ Field → ConlluRow → String
field column row = fromMaybe "" (Array.index row.fields (columnIndex column))

-- | A number written in decimal digits alone.
natural ∷ String → Maybe Int
natural text =
  if Array.null digits || not (Array.all isDigit digits) then Nothing
  else Int.fromString text
  where
  digits = toCharArray text
  isDigit character = character >= '0' && character <= '9'

-- | The word's ID, if the row is a word's.
wordIdOf ∷ RowId → Maybe WordId
wordIdOf id = case id of
  WordRow word → Just word
  _ → Nothing

-- | The row refused at its count of fields, if that is not ten.
countFailures ∷ Int → Array String → Array ConlluFailure
countFailures line fields
  | Array.length fields == fieldCount = []
  | otherwise = [ countFailureAt line fields ]

countFailureAt ∷ Int → Array String → ConlluFailure
countFailureAt line fields =
  failureAt line ColumnsField (countProblem fields)

-- | Each empty field, named at the line. An empty ID is refused as one
-- | that does not read, not twice.
emptyFailuresOf ∷ Int → Array String → Array ConlluFailure
emptyFailuresOf line fields =
  Array.catMaybes (Array.zipWith emptyAt columns fields)
  where
  emptyAt column value
    | value == "" && column /= IdField = Just (emptyFailureAt line column)
    | otherwise = Nothing

emptyFailureAt ∷ Int → Field → ConlluFailure
emptyFailureAt line column = failureAt line column (emptyProblem column)

-- | What the ID says the row is, if it says anything.
idOf ∷ String → Maybe RowId
idOf text = case split (Pattern "-") text, split (Pattern ".") text of
  [ first, last ], _ → rangeOf first last
  _, [ after, index ] → emptyOf after index
  _, _ → map WordRow (wordId text)

rangeOf ∷ String → String → Maybe RowId
rangeOf first last = RangeRow <$> wordId first <*> wordId last

emptyOf ∷ String → String → Maybe RowId
emptyOf after index = map EmptyRow
  (join (mkEmptyPosition <$> natural after <*> natural index))

wordId ∷ String → Maybe WordId
wordId text = natural text >>= mkWordId

columnIndex ∷ Field → Int
columnIndex column = fromMaybe 0 (Array.elemIndex column columns)

countProblem ∷ Array String → String
countProblem fields = "a row has 10 fields separated by tabs; this one has "
  <> show (Array.length fields)

emptyProblem ∷ Field → String
emptyProblem column = fieldName column <> " is empty; write _ for no value"
