-- | Text in UTF-8 as RFC 3629 defines it (section 3), written from that
-- | definition: the string's UTF-16 code units are read as code points
-- | (RFC 2781, section 2.2), and each code point becomes one to four
-- | bytes, by how many bits it needs. A lone surrogate, which no UTF-8
-- | can hold, becomes U+FFFD, as the WHATWG Infra standard converts a
-- | string to scalar values (section 4.7) and as Node writes text to a
-- | file, so the bytes are those a report written as UTF-8 holds (P2-T08
-- | review 1, F6).
module Format.Utf8 (utf8Bytes) where

import Prelude

import Data.Array as Array
import Data.Char (toCharCode)
import Data.Int.Bits (and, or, shl, shr)
import Data.Maybe (Maybe, maybe)
import Data.String.CodeUnits (toCharArray)

-- | A sequence of more than one byte (RFC 3629, section 3, the table):
-- | the mark that starts its lead byte, how far the code point is shifted
-- | into the lead byte, and how far into each continuation byte, six bits
-- | apart, the most significant first.
type Sequence =
  { lead ∷ Int, leadShift ∷ Int, continuationShifts ∷ Array Int }

-- | The largest code point of each length, one byte to three.
oneByteLimit ∷ Int
oneByteLimit = 0x7F

twoByteLimit ∷ Int
twoByteLimit = 0x7FF

threeByteLimit ∷ Int
threeByteLimit = 0xFFFF

firstSurrogate ∷ Int
firstSurrogate = 0xD800

firstLowSurrogate ∷ Int
firstLowSurrogate = 0xDC00

lastSurrogate ∷ Int
lastSurrogate = 0xDFFF

-- | The first code point past the basic plane, and the bits each
-- | surrogate of a pair carries.
supplementaryStart ∷ Int
supplementaryStart = 0x10000

surrogateBits ∷ Int
surrogateBits = 10

replacementCharacter ∷ Int
replacementCharacter = 0xFFFD

twoBytes ∷ Sequence
twoBytes = { lead: 0xC0, leadShift: 6, continuationShifts: [ 0 ] }

threeBytes ∷ Sequence
threeBytes = { lead: 0xE0, leadShift: 12, continuationShifts: [ 6, 0 ] }

fourBytes ∷ Sequence
fourBytes = { lead: 0xF0, leadShift: 18, continuationShifts: [ 12, 6, 0 ] }

-- | The mark that starts each byte after the first.
continuationMark ∷ Int
continuationMark = 0x80

sixBitMask ∷ Int
sixBitMask = 0x3F

-- | The text's bytes in UTF-8, each an octet from 0 to 255.
utf8Bytes ∷ String → Array Int
utf8Bytes text = codePoints (map toCharCode (toCharArray text)) >>=
  codePointBytes

-- | The code points of the UTF-16 code units: a high surrogate followed
-- | by a low one is one code point (RFC 2781, section 2.2), and any other
-- | surrogate stays as it is.
codePoints ∷ Array Int → Array Int
codePoints units = Array.concat (Array.mapWithIndex codePointAt units)
  where
  codePointAt index unit = startedAt unit (unitAt (index - 1))
    (unitAt (index + 1))
  unitAt index = Array.index units index

-- | The code point that starts at the unit, given the units before and
-- | after it: none if it is the low half of a pair.
startedAt ∷ Int → Maybe Int → Maybe Int → Array Int
startedAt unit before after
  | isLow unit && maybe false isHigh before = []
  | isHigh unit && maybe false isLow after = pairedWith unit after
  | otherwise = [ unit ]

-- | The code point of the high surrogate and the low one after it.
pairedWith ∷ Int → Maybe Int → Array Int
pairedWith high after = maybe [] (pure <<< paired high) after

-- | The code point of a high and a low surrogate.
paired ∷ Int → Int → Int
paired high low =
  supplementaryStart + shl (high - firstSurrogate) surrogateBits
    + (low - firstLowSurrogate)

isHigh ∷ Int → Boolean
isHigh unit = unit >= firstSurrogate && unit < firstLowSurrogate

isLow ∷ Int → Boolean
isLow unit = unit >= firstLowSurrogate && unit <= lastSurrogate

-- | One code point's bytes, a surrogate's those of U+FFFD.
codePointBytes ∷ Int → Array Int
codePointBytes value
  | value <= oneByteLimit = [ value ]
  | value <= twoByteLimit = encoded twoBytes value
  | isSurrogate value = encoded threeBytes replacementCharacter
  | value <= threeByteLimit = encoded threeBytes value
  | otherwise = encoded fourBytes value

-- | The lead byte, its mark over the bits above the continuation bytes',
-- | then the continuation bytes, six bits each, the most significant
-- | first.
encoded ∷ Sequence → Int → Array Int
encoded sequence value =
  Array.cons (or sequence.lead (shr value sequence.leadShift))
    (map continuationByte sequence.continuationShifts)
  where
  continuationByte shift = or continuationMark
    (and (shr value shift) sixBitMask)

isSurrogate ∷ Int → Boolean
isSurrogate value = value >= firstSurrogate && value <= lastSurrogate
