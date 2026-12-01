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
  -- | An article, "a", "an" or "the": "The" in "The cold November rain
  -- | is falling." It hangs on a slant under its noun (notation
  -- | reference, section 2.6).
  = Article String
  -- | An adjective, a word that describes a noun: "cold" in the same
  -- | sentence. It hangs on a slant under its noun (section 2.6).
  | Adjective String
  -- | An attributive noun, a noun used to describe another noun:
  -- | "November" in the same sentence. It hangs on a slant under the
  -- | noun it describes (section 2.6).
  | Noun String
  -- | An adverb, a word that says how, when or where: "quietly" in "The
  -- | leaves fall quietly." It hangs on a slant under the verb (section
  -- | 2.6).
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
