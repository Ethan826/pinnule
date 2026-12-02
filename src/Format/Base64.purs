-- | Base64 as RFC 4648 defines it (section 4), written from that
-- | definition: each group of three bytes, 24 bits, becomes four
-- | characters of six bits each from the standard alphabet, the most
-- | significant first; a last group of one or two bytes becomes two or
-- | three characters, its missing bits zero, padded with `=` to four.
module Format.Base64
  ( Base64
  , encodeBytes
  , base64Text
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldMap)
import Data.Int.Bits (and, or, shl, shr)
import Data.Maybe (fromMaybe)
import Data.Monoid (power)
import Data.String.CodeUnits (charAt, singleton)

-- | Bytes written in the base64 alphabet, padded. Only `encodeBytes`
-- | makes one, so its text holds nothing but the alphabet and `=`.
newtype Base64 = Base64 String

-- | How far the encoding has gone: the next byte's index, and the text
-- | of the groups before it.
type Progress = { index ∷ Int, written ∷ String }

-- | The 64 characters, in the order of the values they stand for (RFC
-- | 4648, table 1).
alphabet ∷ String
alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

padding ∷ String
padding = "="

bytesPerGroup ∷ Int
bytesPerGroup = 3

bitsPerByte ∷ Int
bitsPerByte = 8

byteMask ∷ Int
byteMask = 0xFF

sixBitMask ∷ Int
sixBitMask = 0x3F

-- | Where each character's six bits sit in a group's 24, first to last.
characterShifts ∷ Array Int
characterShifts = [ 18, 12, 6, 0 ]

-- | The bytes in base64. Each `Int` is read as a byte by its low eight
-- | bits, which leaves an octet (0 to 255), as a file's bytes are, as it
-- | is.
encodeBytes ∷ Array Int → Base64
encodeBytes bytes = Base64 (groupsFrom bytes { index: 0, written: "" })

base64Text ∷ Base64 → String
base64Text (Base64 text) = text

-- | The text already written, then that of each group from the index on.
groupsFrom ∷ Array Int → Progress → String
groupsFrom bytes progress
  | progress.index >= Array.length bytes = progress.written
  | otherwise = groupsFrom bytes (pastGroup bytes progress)

-- | The text written with the group at the index, and the next index.
pastGroup ∷ Array Int → Progress → Progress
pastGroup bytes { index, written } =
  { index: next, written: written <> groupText (Array.slice index next bytes) }
  where
  next = index + bytesPerGroup

-- | One group of one to three bytes: a character for each six bits that
-- | hold any of its bits, then the padding.
groupText ∷ Array Int → String
groupText group = foldMap characterAt kept <> power padding missing
  where
  missing = bytesPerGroup - Array.length group
  value = shl (Array.foldl appendByte 0 group) (bitsPerByte * missing)
  kept = sixBitsAt value <$> Array.take (Array.length group + 1)
    characterShifts

appendByte ∷ Int → Int → Int
appendByte value byte = or (shl value bitsPerByte) (and byte byteMask)

sixBitsAt ∷ Int → Int → Int
sixBitsAt value shift = and (shr value shift) sixBitMask

-- | The alphabet's character for a value of six bits. The value is masked
-- | to six bits, so it is always one of the alphabet's 64 positions, and
-- | the empty fallback is never taken.
characterAt ∷ Int → String
characterAt value = fromMaybe "" (singleton <$> charAt value alphabet)
