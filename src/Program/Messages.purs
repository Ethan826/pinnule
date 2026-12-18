-- | How the command line words each failure (T04 ruling 6): one line
-- | each, starting with the JSON path or field it concerns.
module Program.Messages
  ( decodeLine
  , decodingLines
  , retiredFormatLine
  , unknownFormatLine
  , validationLine
  , unmeasurableLine
  , unplaceableLine
  , reservedLine
  , svgLine
  , styleLine
  , oneLine
  , module Exports
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Char (toCharCode)
import Data.Foldable (foldMap)
import Data.Int (hexadecimal, toStringAs)
import Data.Maybe (Maybe(..))
import Data.Monoid (power)
import Data.String (joinWith, length, toUpper)
import Data.String.CodeUnits as CodeUnits
import Data.Variant (Variant, match)
import Domain.TextMetrics (Unmeasurable)
import Features.Layout.Failure (ReservedCrossed, Unplaceable)
import Features.Layout.Style (StyleFailure(..))
import Features.Validate (ValidationFailure(..))
import Format.Analysis (AnalysisErrors)
import Format.Json (DecodeFailure)
import Format.Svg (EmptyViewport, InvalidCharacter, UncoveredCharacter)
import Program.Wording (alternativeAt, misplacedLine, tooManyPhraseAdverbsLine)
import Program.Wording (alternativeAt) as Exports

-- | The fewest hexadecimal digits a code point is written with, as in
-- | U+00E9 (The Unicode Standard, appendix A).
codePointDigits ∷ Int
codePointDigits = 4

tab ∷ Int
tab = 0x09

lineFeed ∷ Int
lineFeed = 0x0A

carriageReturn ∷ Int
carriageReturn = 0x0D

-- | The first code unit after the C0 controls.
firstPrintable ∷ Int
firstPrintable = 0x20

delete ∷ Int
delete = 0x7F

lastC1Control ∷ Int
lastC1Control = 0x9F

lineSeparator ∷ Int
lineSeparator = 0x2028

paragraphSeparator ∷ Int
paragraphSeparator = 0x2029

-- | How each refused format ends: what to write instead.
writeFormatTwo ∷ String
writeFormatTwo = "write \"format\": 2 (see skills/pinnule-analysis/format.md)"

-- | An analysis without `"format": 2` (P2-T01 ruling 5), at the document.
retiredFormatLine ∷ String
retiredFormatLine = "document: format 1 is no longer read; " <> writeFormatTwo

-- | An analysis whose `format` is neither 1 nor 2, with the value as
-- | found, at the document (P2-T01, round 2, F2).
unknownFormatLine ∷ String → String
unknownFormatLine found = "document: format " <> found <> " is not known; "
  <> writeFormatTwo

-- | The lines for an analysis that does not decode, one a failure, as
-- | the command line and the skill run's report both write them.
decodingLines ∷ Variant (AnalysisErrors ()) → Array String
decodingLines = match
  { undecodableAnalysis: map decodeLine <<< NonEmptyArray.toArray
  , retiredFormat: const [ retiredFormatLine ]
  , unknownFormat: Array.singleton <<< unknownFormatLine
  }

-- | The text with every character that could break a line or drive a
-- | terminal escaped (see `breaksLine`), so one diagnostic is one line
-- | whatever its parts hold: a file name, a font id, a file system's
-- | message. A backslash stays as it is; the parts that quote text with
-- | `show` have escaped their own. Each such character is one UTF-16 code
-- | unit, so a surrogate pair passes through unchanged.
oneLine ∷ String → String
oneLine text = foldMap escapedUnit (CodeUnits.toCharArray text)

-- | `path: expected …, found …`; the document itself is `document`.
decodeLine ∷ DecodeFailure → String
decodeLine failure = placeOf failure.path <> ": expected " <> failure.expected
  <> ", found "
  <> failure.found

validationLine ∷ ValidationFailure → String
validationLine failure = case failure of
  EmptySentence → "sentence: has no words"
  MalformedWord malformed → malformedLine malformed
  WordsMismatch mismatch → mismatchLine mismatch
  MisplacedRelative misplaced → misplacedLine misplaced
  TooManyPhraseAdverbs place → tooManyPhraseAdverbsLine place

-- | The character, its code point and its word, with the font's id.
unmeasurableLine ∷ String → Int → Unmeasurable → String
unmeasurableLine font alternative missing = alternativeAt alternative
  <> ": "
  <> font
  <> " has no "
  <> show missing.character
  <> " ("
  <> codePointName missing.codePoint
  <> "), in "
  <> show missing.word

-- | The adverb no depth can hang clear of its phrase's lines, and the
-- | phrase.
unplaceableLine ∷ Int → Unplaceable → String
unplaceableLine alternative unplaced = alternativeAt alternative
  <> ": no offset hangs "
  <> show unplaced.adverb
  <> " clear of the lines of the phrase "
  <> show unplaced.phrase

-- | The placement that would cross a ray reserved for a connector.
reservedLine ∷ Int → ReservedCrossed → String
reservedLine alternative crossed = alternativeAt alternative
  <> ": "
  <> crossed.placement
  <> " would cross the ray reserved for a connector"

svgLine
  ∷ Int
  → Variant
      ( emptyViewport ∷ EmptyViewport
      , invalidCharacter ∷ InvalidCharacter
      , uncoveredCharacter ∷ UncoveredCharacter
      )
  → String
svgLine alternative failure = alternativeAt alternative <> ": " <> described
  where
  described = match
    { emptyViewport: const "the drawing has no area"
    , invalidCharacter: forbiddenCharacter
    , uncoveredCharacter: uncoveredCharacterLine
    }
    failure

-- | A failure of the configured font's style, with the font's id.
styleLine ∷ String → StyleFailure → String
styleLine font failure = "font " <> font <> ": " <> styleProblem failure

styleProblem ∷ StyleFailure → String
styleProblem failure = case failure of
  NotPositive field → field <> " must be positive"
  Negative field → field <> " must not be negative"
  Unmet relation → "needs " <> relation

placeOf ∷ String → String
placeOf path
  | path == "" = "document"
  | otherwise = path

malformedLine ∷ { alternative ∷ Int, word ∷ String } → String
malformedLine malformed = alternativeAt malformed.alternative <> ": "
  <> show malformed.word
  <> " is not a word"

-- | The words the tree lacks and those it has beyond the sentence's,
-- | leaving out an empty list.
mismatchLine
  ∷ { alternative ∷ Int, missing ∷ Array String, surplus ∷ Array String }
  → String
mismatchLine mismatch = alternativeAt mismatch.alternative <> ": "
  <> joinWith "; " (Array.catMaybes [ missing, surplus ])
  where
  missing = listedAs "missing from the tree " mismatch.missing
  surplus = listedAs "not in the sentence " mismatch.surplus
  listedAs label words
    | Array.null words = Nothing
    | otherwise = Just (wordsAfter label words)

-- | The label, then each word quoted.
wordsAfter ∷ String → Array String → String
wordsAfter label words = label <> joinWith ", " (map show words)

forbiddenCharacter ∷ InvalidCharacter → String
forbiddenCharacter invalid = show invalid.text <> " holds "
  <> show invalid.character
  <> ", which XML forbids"

-- | The word and the code point the embedded font lacks (P2-T04c ruling
-- | 2).
uncoveredCharacterLine ∷ UncoveredCharacter → String
uncoveredCharacterLine uncovered = show uncovered.text <> " holds "
  <> codePointName uncovered.codePoint
  <> ", which the embedded font does not cover"

-- | U+ and the code point in hexadecimal, at least four digits.
codePointName ∷ Int → String
codePointName codePoint = "U+" <> hexadecimalDigits codePoint

-- | The code unit as it is, or its escape if it would break the line.
escapedUnit ∷ Char → String
escapedUnit unit = escapedAs (toCharCode unit) (CodeUnits.singleton unit)

escapedAs ∷ Int → String → String
escapedAs code written
  | breaksLine code = escapeOf code
  | otherwise = written

-- | A control character of C0 or C1, DEL, or a line or paragraph
-- | separator: what a terminal may move to a new line for, or act on.
breaksLine ∷ Int → Boolean
breaksLine code = code < firstPrintable
  || (code >= delete && code <= lastC1Control)
  || code == lineSeparator
  || code == paragraphSeparator

-- | `\n`, `\r` and `\t` as JSON writes them; any other as `\u` and four
-- | hexadecimal digits.
escapeOf ∷ Int → String
escapeOf code
  | code == lineFeed = "\\n"
  | code == carriageReturn = "\\r"
  | code == tab = "\\t"
  | otherwise = unicodeEscape code

-- | `\u` and the code unit in four hexadecimal digits, as JSON writes it.
unicodeEscape ∷ Int → String
unicodeEscape code = "\\u" <> hexadecimalDigits code

-- | The number in upper-case hexadecimal, at least four digits.
hexadecimalDigits ∷ Int → String
hexadecimalDigits number = power "0" (codePointDigits - length digits)
  <> digits
  where
  digits = toUpper (toStringAs hexadecimal number)
