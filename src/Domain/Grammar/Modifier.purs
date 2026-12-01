-- | What modifies a noun phrase or a verb in this slice: one word, with
-- | nothing modifying it. The constructors name the category of the word,
-- | and each type holds only the categories its position allows: a noun's
-- | modifiers are articles, adjectives and attributive nouns, a verb's are
-- | adverbs.
module Domain.Grammar.Modifier
  ( NounModifier(..)
  , VerbModifier(..)
  , nounModifierWord
  , verbModifierWord
  ) where

import Prelude

-- | A one-word modifier of a noun, with its word as written in the
-- | sentence.
data NounModifier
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
  | AttributiveNoun String

derive instance Eq NounModifier

instance Show NounModifier where
  show modifier = case modifier of
    Article word → shownWith "Article" (show word)
    Adjective word → shownWith "Adjective" (show word)
    AttributiveNoun word → shownWith "AttributiveNoun" (show word)

-- | A one-word modifier of a verb, with its word as written in the
-- | sentence.
data VerbModifier
  -- | An adverb, a word that says how, when or where: "quietly" in "The
  -- | leaves fall quietly." It hangs on a slant under the verb (notation
  -- | reference, section 2.6).
  = Adverb String

derive instance Eq VerbModifier

instance Show VerbModifier where
  show (Adverb word) = shownWith "Adverb" (show word)

nounModifierWord ∷ NounModifier → String
nounModifierWord modifier = case modifier of
  Article word → word
  Adjective word → word
  AttributiveNoun word → word

verbModifierWord ∷ VerbModifier → String
verbModifierWord (Adverb word) = word

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
