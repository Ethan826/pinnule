-- | A CoNLL-U text as physical lines (P2-T06 ruling 1, the CoNLL-U Format
-- | specification): a byte-order mark is dropped, a carriage return before
-- | a line feed is part of the line break, and lines are numbered from 1.
-- | A blank line holds no character at all once its carriage return is
-- | dropped; a line of tabs or spaces is a row. The sentence runs from the
-- | first line that is not blank to the next blank line or the end of
-- | input. Blank lines before and after it, and comment lines after it,
-- | are ignored; a row after it starts a second sentence, which is refused
-- | there. Within the sentence a line that starts with `#` is a comment
-- | and any other is a row.
module Format.Conllu.Lines
  ( Line
  , SentenceLines
  , sentenceLines
  , textOf
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.String (Pattern(..), split, stripPrefix, stripSuffix, trim)
import Data.String.CodeUnits as CodeUnits
import Format.Conllu.Failure (ConlluFailure, Field(..), failureAt)

-- | A physical line, its number counted from 1, and its text without
-- | the line break.
type Line = { number ∷ Int, text ∷ String }

-- | The sentence's comment lines and rows, in order, and the failure of a
-- | second sentence, if there is one.
type SentenceLines =
  { comments ∷ Array Line
  , rows ∷ Array Line
  , failures ∷ Array ConlluFailure
  }

byteOrderMark ∷ String
byteOrderMark = "\xFEFF"

commentMark ∷ String
commentMark = "#"

textKey ∷ String
textKey = "text"

secondSentence ∷ String
secondSentence = "a second sentence starts here; the input holds one"

-- | The sentence's lines, and a second sentence refused at its first
-- | row.
sentenceLines ∷ String → SentenceLines
sentenceLines input =
  { comments: sorted.yes, rows: sorted.no, failures: maybe [] refused after }
  where
  extent = Array.span (not <<< isBlank)
    (Array.dropWhile isBlank (numberedLines input))
  after = Array.find isRow extent.rest
  sorted = Array.partition isComment extent.init
  refused line = [ failureAt line.number IdField secondSentence ]
  isRow line = not (isBlank line || isComment line)

-- | The value of a `# text = …` comment, trimmed; nothing for any other
-- | comment, `# text_en` among them.
textOf ∷ Line → Maybe String
textOf line = do
  comment ← stripPrefix (Pattern commentMark) line.text
  afterKey ← stripPrefix (Pattern textKey) (trim comment)
  value ← stripPrefix (Pattern "=") (trim afterKey)
  pure (trim value)

-- | The input's lines, the byte-order mark dropped and each line's
-- | carriage return with it.
numberedLines ∷ String → Array Line
numberedLines input = Array.mapWithIndex numbered
  (split (Pattern "\n") (withoutMark input))
  where
  numbered index text = { number: index + 1, text: withoutReturn text }

withoutMark ∷ String → String
withoutMark input = fromMaybe input (stripPrefix (Pattern byteOrderMark) input)

withoutReturn ∷ String → String
withoutReturn text = fromMaybe text (stripSuffix (Pattern "\r") text)

isBlank ∷ Line → Boolean
isBlank line = CodeUnits.length line.text == 0

isComment ∷ Line → Boolean
isComment line = stripPrefix (Pattern commentMark) line.text /= Nothing
