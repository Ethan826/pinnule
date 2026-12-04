-- | A possessive modifier, "Elizabeth's" or "his", and what may modify it
-- | (P2-T05 ruling 3). Its own type admits only what Reed and Kellogg
-- | draw on a possessive: articles, adjectives with their adverbs,
-- | attributive nouns and possessives, nested, so that a hand-built
-- | analysis cannot hold a phrase, a coordination or an appositive there.
-- | It is drawn as an adjective is, on a slant under its noun, its
-- | modifiers as modifiers of a modifier (notation reference 2.6, 2.7).
module Domain.Grammar.Possessive
  ( Possessive(..)
  , PossessiveModifier(..)
  , possessiveLabel
  , possessiveWords
  ) where

import Prelude

import Domain.Grammar.Adverb (AdjectivePhrase, adjectivePhraseWords)
import Domain.Grammar.Head (Head, headLabel, headWords)

-- | A possessive word and its modifiers, in the author's order.
newtype Possessive = Possessive
  { -- | The possessive as written, a noun, a pronoun or a name:
    -- | "Master's" in "John lay on his Master's breast.", "his", or
    -- | "King James's". It is written on a slant under its noun.
    head ∷ Head
  , -- | What modifies the possessive: "his" on "Master's" in the same
    -- | sentence. Each hangs on a slant parallel to the possessive's,
    -- | joined to it by a short leg (notation reference 2.7).
    modifiers ∷ Array PossessiveModifier
  }

derive instance Eq Possessive

instance Show Possessive where
  show (Possessive possessive) = shownWith "Possessive" (show possessive)

-- | A modifier of a possessive.
data PossessiveModifier
  -- | An article: "A" on "fool's" in "A fool's bolt is soon shot."
  = PossessiveArticle String
  -- | An adjective with its adverbs: "old" on "man's" in "the old man's
  -- | hat".
  | PossessiveAdjective AdjectivePhrase
  -- | An attributive noun: "college" on "president's" in "the college
  -- | president's house".
  | PossessiveNoun String
  -- | A possessive: "his" on "Master's" in "his Master's breast".
  | NestedPossessive Possessive

derive instance Eq PossessiveModifier

instance Show PossessiveModifier where
  show modifier = case modifier of
    PossessiveArticle word → shownWith "PossessiveArticle" (show word)
    PossessiveAdjective adjective →
      shownWith "PossessiveAdjective" (show adjective)
    PossessiveNoun word → shownWith "PossessiveNoun" (show word)
    NestedPossessive possessive →
      shownWith "NestedPossessive" (show possessive)

-- | The possessive as it is drawn on its slant.
possessiveLabel ∷ Possessive → String
possessiveLabel (Possessive possessive) = headLabel possessive.head

-- | The possessive's words, then each modifier's in turn, in tree order.
possessiveWords ∷ Possessive → Array String
possessiveWords (Possessive possessive) = headWords possessive.head
  <> (possessiveModifierWords =<< possessive.modifiers)

possessiveModifierWords ∷ PossessiveModifier → Array String
possessiveModifierWords modifier = case modifier of
  PossessiveArticle word → [ word ]
  PossessiveAdjective adjective → adjectivePhraseWords adjective
  PossessiveNoun word → [ word ]
  NestedPossessive possessive → possessiveWords possessive

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
