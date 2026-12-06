-- | The analysis in a model's reply to the analysis skill (P2-T08 ruling
-- | 1), or why there is none. A reply is read line by line, a carriage
-- | return and line feed ending a line as a line feed does. Its fenced
-- | blocks follow CommonMark's fenced code blocks (spec 0.31.2, section
-- | 4.5), narrowed to this grammar, which is the whole rule:
-- |
-- | - an opening fence is a line that starts with exactly three backticks,
-- |   the fourth character not a backtick, then an info string with no
-- |   backtick; a line of four or more backticks, or of tildes, is an
-- |   ordinary line, and no indentation is allowed;
-- | - a closing fence is three backticks followed only by spaces and
-- |   tabs; every line between the two is content, and an opening fence
-- |   with no closing fence runs to the end of the reply.
-- |
-- | The analysis is the last block whose info string, trimmed of spaces
-- | and tabs, is exactly `json`, with no fallback to an earlier one; the
-- | reply itself is never changed. Which block is the analysis is the
-- | owner's ruling and has no published source.
module Format.Reply
  ( ReplyOutcome(..)
  , analysisBlock
  , readReply
  ) where

import Prelude

import Data.Argonaut.Parser (jsonParser)
import Data.Array as Array
import Data.Either (either)
import Data.FoldableWithIndex (foldlWithIndex)
import Data.Maybe (Maybe(..), maybe)
import Data.String (Pattern(..), joinWith, split)
import Data.String.CodeUnits as CodeUnits
import Data.Variant (Variant)
import Domain.Grammar (Analysis)
import Format.Analysis (AnalysisErrors, analysisOf)

-- | What reading a reply found, in the order the outcomes are decided.
data ReplyOutcome
  -- | No analysis block: a reply that declines, or prose only.
  = NoJsonFound
  -- | The block's content is not JSON, with the parser's message.
  | NotJson String
  -- | The JSON is not an analysis, with every failure of the decoder.
  | DoesNotDecode (Variant (AnalysisErrors ()))
  -- | The analysis the block holds.
  | Analyzed Analysis

derive instance Eq ReplyOutcome

instance Show ReplyOutcome where
  show outcome = case outcome of
    NoJsonFound → "NoJsonFound"
    NotJson message → shownWith "NotJson" (show message)
    DoesNotDecode failure → shownWith "DoesNotDecode" (show failure)
    Analyzed analysis → shownWith "Analyzed" (show analysis)

-- | A block being read: its info string and the index of its first
-- | content line.
type Open = { info ∷ String, start ∷ Int }

-- | The reading so far: the block open, if any, and the content of the
-- | last analysis block closed.
type Reading = { open ∷ Maybe Open, last ∷ Maybe String }

fence ∷ String
fence = "```"

backtick ∷ String
backtick = "`"

analysisInfo ∷ String
analysisInfo = "json"

-- | The characters trimmed from an info string and allowed after a
-- | closing fence.
blanks ∷ Array Char
blanks = [ ' ', '\t' ]

-- | The analysis, or why the reply has none: no analysis block, content
-- | that is not JSON, or JSON that does not decode.
readReply ∷ String → ReplyOutcome
readReply reply = maybe NoJsonFound outcomeOf (analysisBlock reply)

-- | The content of the reply's last analysis block, its lines joined by
-- | line feeds.
analysisBlock ∷ String → Maybe String
analysisBlock reply = finished (foldlWithIndex (step lines) start lines)
  where
  lines = replyLines reply
  start = { open: Nothing, last: Nothing }
  finished reading = maybe reading.last
    (closedWith lines (Array.length lines) reading.last)
    reading.open

-- | Parsed first, so that text that is not JSON keeps the parser's
-- | message; then the JSON parsed, and only that, decoded (review 2, F3).
outcomeOf ∷ String → ReplyOutcome
outcomeOf content = either NotJson decoded (jsonParser content)
  where
  decoded json = either DoesNotDecode Analyzed (analysisOf json)

-- | The reply's lines, a carriage return before a line feed dropped: only
-- | a line a line feed ended, which is every line but the last, can lose
-- | one.
replyLines ∷ String → Array String
replyLines reply = Array.mapWithIndex endedAt parts
  where
  parts = split (Pattern "\n") reply
  lastIndex = Array.length parts - 1
  endedAt index line
    | index < lastIndex = withoutReturn line
    | otherwise = line

-- | One line read: inside a block, a closing fence closes it and any
-- | other line is content; outside, an opening fence opens one.
step ∷ Array String → Int → Reading → String → Reading
step lines index reading line = case reading.open of
  Just open
    | isClosingFence line → reading
        { open = Nothing, last = closedWith lines index reading.last open }
    | otherwise → reading
  Nothing → reading { open = openedBy following line }
  where
  following = index + 1

-- | The block's content, its lines up to the end given, if it is an
-- | analysis block; otherwise the last one's.
closedWith ∷ Array String → Int → Maybe String → Open → Maybe String
closedWith lines end last open
  | trimmed open.info == analysisInfo = Just (contentOf lines open.start end)
  | otherwise = last

-- | The lines from the start up to the end, joined by line feeds.
contentOf ∷ Array String → Int → Int → String
contentOf lines start end = joinWith "\n" (Array.slice start end lines)

-- | The block a line opens, its content starting at the index given, if
-- | the line is an opening fence.
openedBy ∷ Int → String → Maybe Open
openedBy start line = { info: _, start } <$> openingInfo line

-- | The info string, if the line is an opening fence: three backticks,
-- | then text with no backtick.
openingInfo ∷ String → Maybe String
openingInfo line =
  CodeUnits.stripPrefix (Pattern fence) line >>= withoutBacktick

withoutBacktick ∷ String → Maybe String
withoutBacktick info
  | CodeUnits.contains (Pattern backtick) info = Nothing
  | otherwise = Just info

isClosingFence ∷ String → Boolean
isClosingFence line =
  maybe false allBlank (CodeUnits.stripPrefix (Pattern fence) line)

allBlank ∷ String → Boolean
allBlank text = Array.all isBlank (CodeUnits.toCharArray text)

isBlank ∷ Char → Boolean
isBlank character = Array.elem character blanks

-- | The text without leading and trailing spaces and tabs.
trimmed ∷ String → String
trimmed text = CodeUnits.fromCharArray (dropBlanks (Array.reverse kept))
  where
  kept = dropBlanks (Array.reverse (CodeUnits.toCharArray text))
  dropBlanks = Array.dropWhile isBlank

-- | The line without a carriage return at its end.
withoutReturn ∷ String → String
withoutReturn line =
  maybe line identity (CodeUnits.stripSuffix (Pattern "\r") line)

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
