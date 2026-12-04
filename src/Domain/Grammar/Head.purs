-- | What heads a noun phrase. The constructors name the category of the
-- | word; the slot it fills names its function.
module Domain.Grammar.Head
  ( Head(..)
  , headLabel
  , headWords
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.String (joinWith)
import Domain.Grammar.Word (NameWord, nameWordText)

-- | The head of a noun phrase, with its words as written in the sentence.
data Head
  -- | A noun, a word that names a person, place, thing or idea: "Love" in
  -- | "Love conquers." It is written on the baseline (notation
  -- | reference, sections 2.1 and 2.2).
  = Noun String
  -- | A pronoun, a word that stands in for a noun: "She" in "She sings."
  -- | It is written on the baseline as a noun is (sections 2.1 and 2.2).
  | Pronoun String
  -- | A name of several words, the name of one person, place or thing:
  -- | "St. Paul" in "St. Paul, the apostle, was beheaded." Its inside is
  -- | not analyzed: it is written as one label, its words joined by
  -- | single spaces, wherever a noun would be (section 2.21, P2-T05
  -- | ruling 1).
  -- | Each word holds no whitespace of any kind (`mkNameWord`).
  | Name (NonEmptyArray NameWord)

derive instance Eq Head

instance Show Head where
  show head = case head of
    Noun word → shownWith "Noun" (show word)
    Pronoun word → shownWith "Pronoun" (show word)
    Name words → shownWith "Name" (show words)

-- | The head as it is drawn: its word, or a name's words joined by single
-- | spaces (P2-T05 ruling 1).
headLabel ∷ Head → String
headLabel head = joinWith " " (headWords head)

-- | The head's written words, each compared with the sentence on its own.
headWords ∷ Head → Array String
headWords head = case head of
  Noun word → [ word ]
  Pronoun word → [ word ]
  Name words → nameTexts words

-- | A name's words as written.
nameTexts ∷ NonEmptyArray NameWord → Array String
nameTexts words = map nameWordText (NonEmptyArray.toArray words)

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
