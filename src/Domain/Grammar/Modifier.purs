-- | What modifies a noun phrase or a predicate in this slice: one word,
-- | with nothing modifying it. The constructors name the category of the
-- | word. A `Noun` here is attributive, as "November" in "November rain";
-- | it shares its name with the head's `Noun` because the category is the
-- | same, so this module is imported qualified beside `Domain.Grammar.Head`.
module Domain.Grammar.Modifier
  ( Modifier(..)
  , modifierWord
  ) where

import Prelude

-- | A one-word modifier, with its word as written in the sentence.
data Modifier
  = Article String
  | Adjective String
  | Noun String
  | Adverb String

derive instance Eq Modifier

instance Show Modifier where
  show modifier = case modifier of
    Article word → shownWith "Article" (show word)
    Adjective word → shownWith "Adjective" (show word)
    Noun word → shownWith "Noun" (show word)
    Adverb word → shownWith "Adverb" (show word)

modifierWord ∷ Modifier → String
modifierWord modifier = case modifier of
  Article word → word
  Adjective word → word
  Noun word → word
  Adverb word → word

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
