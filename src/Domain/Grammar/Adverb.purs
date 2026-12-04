-- | An adjective or an adverb with the adverbs that modify it, to any
-- | depth (notation reference 2.7, P2-T02), re-exported by
-- | `Domain.Grammar.Modifier`. Neither holds a noun phrase, so they stand
-- | apart from the modifiers that do.
module Domain.Grammar.Adverb
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , plainAdjective
  , plainAdverb
  , adjectivePhraseWords
  , adverbPhraseWords
  ) where

import Prelude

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

-- | The adjective's word, then each of its modifiers' words in turn, in
-- | tree order.
adjectivePhraseWords ∷ AdjectivePhrase → Array String
adjectivePhraseWords (AdjectivePhrase adjective) =
  [ adjective.word ] <> (adverbPhraseWords =<< adjective.modifiers)

-- | The adverb's word, then each of its modifiers' words in turn, in tree
-- | order.
adverbPhraseWords ∷ AdverbPhrase → Array String
adverbPhraseWords (AdverbPhrase adverb) =
  [ adverb.word ] <> (adverbPhraseWords =<< adverb.modifiers)

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
