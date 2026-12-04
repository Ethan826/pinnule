-- | What a word of an analysis may be: not empty, and holding none of the
-- | whitespace that splits a sentence into words. `Features.Validate`
-- | reports a word that is not one. A word of a name holds no whitespace
-- | of any kind Unicode names: its constructor is hidden, so only
-- | `mkNameWord` builds one, and a name built by hand holds no thin space
-- | any more than a decoded one (P2-T05 ruling 1, review rounds 1 and 2,
-- | F4). `Format.Analysis` refuses a word that is not one at its path.
module Domain.Grammar.Word
  ( NameWord
  , whitespace
  , isWord
  , mkNameWord
  , nameWordText
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Data.String as String
import Data.String.CodeUnits (toCharArray)

-- | A word of a name: not empty, with no Unicode whitespace. Only
-- | `mkNameWord` builds one.
newtype NameWord = NameWord String

derive instance Eq NameWord

instance Show NameWord where
  show (NameWord text) = "(NameWord " <> show text <> ")"

-- | Space, tab, line feed, carriage return and no-break space. They split
-- | the sentence into words, and no tree word may hold one.
whitespace ∷ Array Char
whitespace = [ ' ', '\t', '\n', '\r', '\x00A0' ]

-- | Every character with the White_Space property in the Unicode
-- | Character Database (PropList.txt, Unicode 15.1): the controls from tab
-- | to carriage return, space, next line, no-break space, Ogham space
-- | mark, the spaces from en quad to hair space, the line and paragraph
-- | separators, the narrow no-break space, the medium mathematical space
-- | and the ideographic space. All lie in the Basic Multilingual Plane,
-- | so each is one code unit.
unicodeWhitespace ∷ Array Char
unicodeWhitespace =
  [ '\t'
  , '\n'
  , '\x000B'
  , '\x000C'
  , '\r'
  , ' '
  , '\x0085'
  , '\x00A0'
  , '\x1680'
  , '\x2000'
  , '\x2001'
  , '\x2002'
  , '\x2003'
  , '\x2004'
  , '\x2005'
  , '\x2006'
  , '\x2007'
  , '\x2008'
  , '\x2009'
  , '\x200A'
  , '\x2028'
  , '\x2029'
  , '\x202F'
  , '\x205F'
  , '\x3000'
  ]

-- | Whether the text is one word: not empty, with no whitespace.
isWord ∷ String → Boolean
isWord = wordWithout whitespace

-- | The text as a word of a name, if it is one: not empty, with no
-- | Unicode whitespace at all.
mkNameWord ∷ String → Maybe NameWord
mkNameWord text
  | wordWithout unicodeWhitespace text = Just (NameWord text)
  | otherwise = Nothing

-- | The word as written.
nameWordText ∷ NameWord → String
nameWordText (NameWord text) = text

-- | Whether the text is not empty and holds none of the characters.
wordWithout ∷ Array Char → String → Boolean
wordWithout excluded text = not (String.null text)
  && not (Array.any (flip Array.elem excluded) (toCharArray text))
