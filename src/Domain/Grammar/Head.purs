-- | What heads a noun phrase. The constructors name the category of the
-- | word; the slot it fills names its function.
module Domain.Grammar.Head
  ( Head(..)
  , headLabel
  , headWords
  , isRelative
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
  -- | A relative pronoun, the word that joins a relative clause to its
  -- | antecedent, any word the analyst writes: "that" in "They that
  -- | touch pitch will be defiled." It is written where its function in
  -- | its own clause puts it, and the connector meets the right end of
  -- | its line (notation reference 2.19, P3-T02b ruling 1).
  | Relative String
  -- | A word the sentence leaves out, which the analysis names: the
  -- | relative "(that)" in "the greatest sages the world ever saw", the
  -- | antecedent "(thing)" in "He did what was right." It is drawn in
  -- | parentheses, as an understood joiner is, and is not a written word
  -- | (P3-T02b ruling 1).
  | Understood Head

derive instance Eq Head

instance Show Head where
  show head = case head of
    Noun word → shownWith "Noun" (show word)
    Pronoun word → shownWith "Pronoun" (show word)
    Name words → shownWith "Name" (show words)
    Relative word → shownWith "Relative" (show word)
    Understood understood → shownWith "Understood" (show understood)

-- | The head as it is drawn: its word, or a name's words joined by single
-- | spaces (P2-T05 ruling 1); an understood one in parentheses.
headLabel ∷ Head → String
headLabel head = case head of
  Understood understood → parenthesized (headLabel understood)
  _ → joinWith " " (headWords head)
  where
  parenthesized text = "(" <> text <> ")"

-- | The head's written words, each compared with the sentence on its own;
-- | an understood head has none.
headWords ∷ Head → Array String
headWords head = case head of
  Noun word → [ word ]
  Pronoun word → [ word ]
  Name words → nameTexts words
  Relative word → [ word ]
  Understood _ → []

-- | Whether the head is a relative word, written or understood once.
isRelative ∷ Head → Boolean
isRelative head = case head of
  Relative _ → true
  Understood (Relative _) → true
  _ → false

-- | A name's words as written.
nameTexts ∷ NonEmptyArray NameWord → Array String
nameTexts words = map nameWordText (NonEmptyArray.toArray words)

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
