-- | What modifies a noun phrase or a verb. The constructors name the
-- | category of the word, and each type holds only the categories its
-- | position allows: a noun's modifiers are articles, adjectives and
-- | attributive nouns, a verb's are adverbs. An adjective or an adverb may
-- | itself be modified by adverbs, to any depth (notation reference,
-- | section 2.7); an article and an attributive noun are one word.
module Domain.Grammar.Modifier
  ( NounModifier(..)
  , VerbModifier(..)
  , AdjectivePhrase(..)
  , AdverbPhrase(..)
  , plainAdjective
  , plainAdverb
  , nounModifierWord
  , verbModifierWord
  , nounModifierWords
  , verbModifierWords
  , adverbPhraseWords
  ) where

import Prelude

-- | A modifier of a noun, with its word as written in the sentence.
data NounModifier
  -- | An article, "a", "an" or "the": "The" in "The cold November rain
  -- | is falling." It hangs on a slant under its noun (notation
  -- | reference, section 2.6).
  = Article String
  -- | An adjective, a word that describes a noun, with the adverbs that
  -- | modify it: "cold" in the same sentence, or "enjoyable" with
  -- | "highly" in "A highly enjoyable entertainment was provided." It
  -- | hangs on a slant under its noun (sections 2.6 and 2.7).
  | Adjective AdjectivePhrase
  -- | An attributive noun, a noun used to describe another noun:
  -- | "November" in "The cold November rain is falling." It hangs on a
  -- | slant under the noun it describes (section 2.6).
  | AttributiveNoun String

derive instance Eq NounModifier

instance Show NounModifier where
  show modifier = case modifier of
    Article word → shownWith "Article" (show word)
    Adjective adjective → shownWith "Adjective" (show adjective)
    AttributiveNoun word → shownWith "AttributiveNoun" (show word)

-- | A modifier of a verb.
data VerbModifier
  -- | An adverb, a word that says how, when or where, with the adverbs
  -- | that modify it: "quietly" with "very" in "The leaves fall very
  -- | quietly." It hangs on a slant under the verb (notation reference,
  -- | sections 2.6 and 2.7).
  = Adverb AdverbPhrase

derive instance Eq VerbModifier

instance Show VerbModifier where
  show (Adverb adverb) = shownWith "Adverb" (show adverb)

-- | An adjective and the adverbs that modify it.
newtype AdjectivePhrase = AdjectivePhrase
  { -- | The adjective as written: "enjoyable" in "A highly enjoyable
    -- | entertainment was provided." It is written on a slant under its
    -- | noun (notation reference, section 2.6).
    word ∷ String
  , -- | The adverbs that modify the adjective: "highly" in the same
    -- | sentence. Each hangs on its own slant, parallel to the
    -- | adjective's, joined to it by a short leg (section 2.7).
    modifiers ∷ Array AdverbPhrase
  }

derive instance Eq AdjectivePhrase

instance Show AdjectivePhrase where
  show (AdjectivePhrase phrase) = shownWith "AdjectivePhrase" (show phrase)

-- | An adverb and the adverbs that modify it, to any depth.
newtype AdverbPhrase = AdverbPhrase
  { -- | The adverb as written: "rapidly" in "We now travel still more
    -- | rapidly." It is written on a slant under the word it modifies
    -- | (notation reference, sections 2.6 and 2.7).
    word ∷ String
  , -- | The adverbs that modify this one: "more" under "rapidly", and
    -- | "still" under "more", in the same sentence. Each hangs on its own
    -- | slant, parallel to this one's, joined to it by a short leg
    -- | (section 2.7).
    modifiers ∷ Array AdverbPhrase
  }

derive instance Eq AdverbPhrase

instance Show AdverbPhrase where
  show (AdverbPhrase phrase) = shownWith "AdverbPhrase" (show phrase)

-- | An adjective that nothing modifies.
plainAdjective ∷ String → AdjectivePhrase
plainAdjective word = AdjectivePhrase { word, modifiers: [] }

-- | An adverb that nothing modifies.
plainAdverb ∷ String → AdverbPhrase
plainAdverb word = AdverbPhrase { word, modifiers: [] }

-- | The modifier's own word, without the words that modify it.
nounModifierWord ∷ NounModifier → String
nounModifierWord modifier = case modifier of
  Article word → word
  Adjective (AdjectivePhrase adjective) → adjective.word
  AttributiveNoun word → word

-- | The modifier's own word, without the words that modify it.
verbModifierWord ∷ VerbModifier → String
verbModifierWord (Adverb (AdverbPhrase adverb)) = adverb.word

-- | The modifier's own word, then every word that modifies it, in tree
-- | order.
nounModifierWords ∷ NounModifier → Array String
nounModifierWords modifier = case modifier of
  Article word → [ word ]
  Adjective adjective → adjectivePhraseWords adjective
  AttributiveNoun word → [ word ]

-- | The modifier's own word, then every word that modifies it, in tree
-- | order.
verbModifierWords ∷ VerbModifier → Array String
verbModifierWords (Adverb adverb) = adverbPhraseWords adverb

-- | The adverb's word, then each of its modifiers' words in turn, in tree
-- | order.
adverbPhraseWords ∷ AdverbPhrase → Array String
adverbPhraseWords (AdverbPhrase adverb) =
  [ adverb.word ] <> (adverbPhraseWords =<< adverb.modifiers)

-- | The adjective's word, then each of its modifiers' words in turn, in
-- | tree order.
adjectivePhraseWords ∷ AdjectivePhrase → Array String
adjectivePhraseWords (AdjectivePhrase adjective) =
  [ adjective.word ] <> (adverbPhraseWords =<< adjective.modifiers)

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
