-- | The font a drawing embeds (P2-T04c ruling 1): one `<style>` element
-- | holding one `@font-face` rule (CSS Fonts Level 4) under the family
-- | the labels name, its source the WOFF file as a base64 `data:` URL
-- | (RFC 2397), so a viewer without the font installed draws the words
-- | with the advances layout measured. A word holding a code point the
-- | embedded font does not cover would be drawn in a fallback font the
-- | layout did not measure, so it is refused (ruling 2).
module Format.Svg.FontFace
  ( EmbeddedFont
  , UncoveredCharacter
  , fontFaceElement
  , firstUncovered
  ) where

import Prelude

import Data.Array as Array
import Data.Char (toCharCode)
import Data.Foldable (foldMap, sum)
import Data.Int (hexadecimal, toStringAs)
import Data.Maybe (Maybe, maybe)
import Data.Set (Set)
import Data.Set as Set
import Data.String.CodePoints (CodePoint, singleton, toCodePointArray)
import Data.String.CodeUnits (toCharArray)
import Domain.FontInstance (FontWeight, weightText)
import Format.Base64 (Base64, base64Text)

-- | The family the face is named for, the WOFF file's bytes in base64,
-- | and the code points the file covers.
type EmbeddedFont =
  { family ∷ String, woff ∷ Base64, codePoints ∷ Set Int }

-- | A word, and the first of its code points the embedded font lacks.
type UncoveredCharacter = { text ∷ String, codePoint ∷ Int }

-- | What a CSS string may not hold as it is (`"` and `\`), and what XML
-- | element content may not (`&` and `<`) or reads as markup (`>`), and
-- | the line breaks a CSS string may not hold.
escapedInFamily ∷ Array Int
escapedInFamily = [ 0x22, 0x5C, 0x26, 0x3C, 0x3E, 0x0A, 0x0D ]

-- | The first code point outside the Basic Multilingual Plane, U+10000.
supplementaryStart ∷ Int
supplementaryStart = 0x10000

highSurrogateStart ∷ Int
highSurrogateStart = 0xD800

lowSurrogateStart ∷ Int
lowSurrogateStart = 0xDC00

-- | How many low surrogates follow each high one.
surrogateSpan ∷ Int
surrogateSpan = 0x400

-- | The `<style>` element and its line, the weight given when the
-- | instance names one, so a viewer matches the face to the labels'
-- | `font-weight` rather than choosing or synthesizing another.
fontFaceElement ∷ Maybe FontWeight → EmbeddedFont → String
fontFaceElement weight font = "<style>@font-face { font-family: "
  <> cssString font.family
  <> "; "
  <> maybe "" weightDescriptor weight
  <> "src: url(\"data:font/woff;base64,"
  <> base64Text font.woff
  <> "\") format(\"woff\"); }</style>\n"

-- | The first code point of the text outside the set, if any.
firstUncovered ∷ Set Int → String → Maybe Int
firstUncovered covered text =
  Array.find uncovered (codePointNumber <$> toCodePointArray text)
  where
  uncovered codePoint = not (Set.member codePoint covered)

weightDescriptor ∷ FontWeight → String
weightDescriptor weight = "font-weight: " <> weightText weight <> "; "

-- | The text in double quotes, each character `escapedInFamily` names
-- | written as a CSS escape: a backslash, its code point in hexadecimal
-- | and a space, which ends the escape (CSS Syntax Level 3, 4.3.7). What
-- | remains needs no XML escaping, so the parser reads the rule as written.
cssString ∷ String → String
cssString text = "\"" <> foldMap escaped (toCodePointArray text) <> "\""

escaped ∷ CodePoint → String
escaped codePoint = escapedAs (codePointNumber codePoint) codePoint

escapedAs ∷ Int → CodePoint → String
escapedAs number codePoint
  | Array.elem number escapedInFamily = hexEscape number
  | otherwise = singleton codePoint

hexEscape ∷ Int → String
hexEscape number = "\\" <> toStringAs hexadecimal number <> " "

-- | The code point's number, from its one or two UTF-16 code units: one
-- | unit is the number itself, and two are a surrogate pair (The Unicode
-- | Standard, section 3.9, D91). `toCodePointArray` never makes a code
-- | point of no units.
codePointNumber ∷ CodePoint → Int
codePointNumber codePoint = case units of
  [ high, low ] → fromSurrogates high low
  _ → sum units
  where
  units = toCharCode <$> toCharArray (singleton codePoint)

fromSurrogates ∷ Int → Int → Int
fromSurrogates high low = supplementaryStart
  + (high - highSurrogateStart) * surrogateSpan
  + (low - lowSurrogateStart)
