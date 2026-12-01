-- | What heads a noun phrase. The constructors name the category of the
-- | word; the slot it fills names its function.
module Domain.Grammar.Head
  ( Head(..)
  , headWord
  ) where

import Prelude

-- | The head of a noun phrase, with its word as written in the sentence.
data Head
  -- | A noun, a word that names a person, place, thing or idea: "Love" in
  -- | "Love conquers." It is written on the baseline (notation
  -- | reference, sections 2.1 and 2.2).
  = Noun String
  -- | A pronoun, a word that stands in for a noun: "She" in "She sings."
  -- | It is written on the baseline as a noun is (sections 2.1 and 2.2).
  | Pronoun String

derive instance Eq Head

instance Show Head where
  show head = case head of
    Noun word → shownWith "Noun" (show word)
    Pronoun word → shownWith "Pronoun" (show word)

headWord ∷ Head → String
headWord head = case head of
  Noun word → word
  Pronoun word → word

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
