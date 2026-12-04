-- | What modifies a verb: an adverb, with the adverbs that modify it, a
-- | prepositional phrase (notation reference, sections 2.6 to 2.8), or
-- | several of these joined by conjunctions (2.13). It has a module of
-- | its own because a noun's modifiers (`Domain.Grammar.Modifier`) name a
-- | phrase `Prepositional` too.
module Domain.Grammar.VerbModifier
  ( VerbModifier(..)
  , verbModifierWord
  , verbModifierWords
  ) where

import Prelude

import Domain.Grammar.Coordination (Coordinated, coordinatedWords)
import Domain.Grammar.Modifier
  ( AdverbPhrase(..)
  , PrepPhrase(..)
  , adverbPhraseWords
  )
import Domain.Grammar.NounWords (prepPhraseWords)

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
  -- | Modifiers joined by conjunctions: "deliberately and presumptuously"
  -- | in "Some men sin deliberately and presumptuously." Each hangs on its
  -- | own slant, side by side, a dotted line crossing them with each
  -- | gap's conjunction above it (section 2.13, P2-T04b). The format
  -- | admits adverbs and phrases as its items, and no correlative.
  | Coordinate (Coordinated VerbModifier)

derive instance Eq VerbModifier

instance Show VerbModifier where
  show modifier = case modifier of
    Adverb adverb → shownWith "Adverb" (show adverb)
    Prepositional phrase → shownWith "Prepositional" (show phrase)
    Coordinate coordinated → shownWith "Coordinate" (show coordinated)

-- | The modifier's own word, without the words that modify it: for a
-- | phrase, its preposition; for a coordination, its first item's.
verbModifierWord ∷ VerbModifier → String
verbModifierWord modifier = case modifier of
  Adverb (AdverbPhrase adverb) → adverb.word
  Prepositional (PrepPhrase phrase) → phrase.preposition.word
  Coordinate coordinated → verbModifierWord coordinated.first

-- | The modifier's own word, then every word that modifies it, in tree
-- | order; a coordination's items with their written joiners, an
-- | understood joiner not counted.
verbModifierWords ∷ VerbModifier → Array String
verbModifierWords modifier = case modifier of
  Adverb adverb → adverbPhraseWords adverb
  Prepositional phrase → prepPhraseWords phrase
  Coordinate coordinated → coordinatedWords verbModifierWords coordinated

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
