-- | What modifies a verb: an adverb, with the adverbs that modify it, or
-- | a prepositional phrase (notation reference, sections 2.6 to 2.8). It
-- | has a module of its own because a noun's modifiers
-- | (`Domain.Grammar.Modifier`) name a phrase `Prepositional` too.
module Domain.Grammar.VerbModifier
  ( VerbModifier(..)
  , verbModifierWord
  , verbModifierWords
  ) where

import Prelude

import Domain.Grammar.Modifier
  ( AdverbPhrase(..)
  , PrepPhrase(..)
  , adverbPhraseWords
  , prepPhraseWords
  )

-- | A modifier of a verb.
data VerbModifier
  -- | An adverb, a word that says how, when or where, with the adverbs
  -- | that modify it: "quietly" with "very" in "The leaves fall very
  -- | quietly." It hangs on a slant under the verb (notation reference,
  -- | sections 2.6 and 2.7).
  = Adverb AdverbPhrase
  -- | A prepositional phrase that says how, when or where: "upon the
  -- | rapidity of vibration" in "The pitch of the musical note depends
  -- | upon the rapidity of vibration." It hangs on a slant carrying the
  -- | preposition under the verb, its object on a horizontal (section
  -- | 2.8).
  | Prepositional PrepPhrase

derive instance Eq VerbModifier

instance Show VerbModifier where
  show modifier = case modifier of
    Adverb adverb → shownWith "Adverb" (show adverb)
    Prepositional phrase → shownWith "Prepositional" (show phrase)

-- | The modifier's own word, without the words that modify it: for a
-- | phrase, its preposition.
verbModifierWord ∷ VerbModifier → String
verbModifierWord modifier = case modifier of
  Adverb (AdverbPhrase adverb) → adverb.word
  Prepositional (PrepPhrase phrase) → phrase.preposition.word

-- | The modifier's own word, then every word that modifies it, in tree
-- | order.
verbModifierWords ∷ VerbModifier → Array String
verbModifierWords modifier = case modifier of
  Adverb adverb → adverbPhraseWords adverb
  Prepositional phrase → prepPhraseWords phrase

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
