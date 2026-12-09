-- | What completes a verb besides its object (notation reference 2.4 and
-- | 2.5; P3-T01 ruling 1): a subjective complement, an attribute of the
-- | subject after a verb that links the subject to it, and an objective
-- | complement, an attribute of the direct object after it (decision
-- | 0002). An attribute is a noun phrase or an adjective with its adverbs,
-- | or two or more of these joined by conjunctions.
module Domain.Grammar.Complement
  ( Attribute(..)
  , Complement(..)
  , complementAttribute
  , attributeWords
  , complementWords
  ) where

import Prelude

import Domain.Grammar.Adverb (AdjectivePhrase, adjectivePhraseWords)
import Domain.Grammar.Coordination (Compound, compoundWords)
import Domain.Grammar.Modifier (NounPhrase)
import Domain.Grammar.NounWords (nounPhraseWords)

-- | One attribute.
data Attribute
  -- | A noun phrase: "life" with "the" and "of the sentence" in "The verb
  -- | is the life of the sentence." It stands behind the complement
  -- | divider, its modifiers hanging under it as an object's do (notation
  -- | reference, section 2.4).
  = NounAttribute NounPhrase
  -- | An adjective with its adverbs: "vulgar" in "Slang is vulgar." It is
  -- | written on the line behind the complement divider, each adverb
  -- | hanging from it on a slant (section 2.4, P3-T01 ruling 5).
  | AdjectiveAttribute AdjectivePhrase

derive instance Eq Attribute

instance Show Attribute where
  show attribute = case attribute of
    NounAttribute phrase → shownWith "NounAttribute" (show phrase)
    AdjectiveAttribute adjective →
      shownWith "AdjectiveAttribute" (show adjective)

-- | A verb's complement, an attribute or a coordination of attributes.
data Complement
  -- | An attribute of the subject: "vulgar" in "Slang is vulgar." It
  -- | follows the verb behind a divider that slants back toward the
  -- | subject (notation reference, section 2.4).
  = Subjective (Compound Attribute)
  -- | An attribute of the direct object: "queen" in "They made Victoria
  -- | queen." It follows the object behind the same slanted divider
  -- | (section 2.5, decision 0002).
  | Objective (Compound Attribute)

derive instance Eq Complement

instance Show Complement where
  show complement = case complement of
    Subjective attributes → shownWith "Subjective" (show attributes)
    Objective attributes → shownWith "Objective" (show attributes)

-- | The attribute or attributes, whichever kind of complement holds them.
complementAttribute ∷ Complement → Compound Attribute
complementAttribute complement = case complement of
  Subjective attributes → attributes
  Objective attributes → attributes

-- | The written words of an attribute or a coordination of them, in tree
-- | order; an understood joiner is not counted.
attributeWords ∷ Compound Attribute → Array String
attributeWords = compoundWords oneAttributeWords

-- | The written words of the complement, in tree order.
complementWords ∷ Complement → Array String
complementWords complement = attributeWords (complementAttribute complement)

-- | The noun phrase's words, or the adjective's and its adverbs'.
oneAttributeWords ∷ Attribute → Array String
oneAttributeWords attribute = case attribute of
  NounAttribute phrase → nounPhraseWords phrase
  AdjectiveAttribute adjective → adjectivePhraseWords adjective

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
