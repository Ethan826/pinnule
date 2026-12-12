-- | The notation rules for a complement (P3-T01 rulings 4 and 5): behind
-- | a `Complement` divider, an attribute is a part like an object's. A
-- | noun phrase is its slot, as an object's is (`Features.Notation` gives
-- | the slot); an adjective is written on the line as a head word, each of
-- | its adverbs hanging from it on a slant as a verb's adverbs hang, their
-- | own adverbs on P2-T02's legs; a compound opens as a fork after the
-- | divider, as a compound object does (P2-T04 ruling 4).
module Features.Notation.Complements
  ( complementContinuations
  , attributePart
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), maybe)
import Domain.Diagram
  ( Port(..)
  , Conjunct
  , Continuation
  , Divider(..)
  , Fork
  , Part(..)
  , Role(..)
  , Sides(..)
  , Slot
  )
import Domain.Grammar.Complement
  ( Attribute(..)
  , Complement
  , complementAttribute
  )
import Domain.Grammar.Coordination (Compound(..), Coordinated)
import Domain.Grammar.Modifier (AdjectivePhrase(..), NounPhrase)
import Features.Notation.Appositives (joinerLabel)
import Features.Notation.Slants (adverbBranch)

-- | The complement, if there is one, behind a `Complement` divider in the
-- | role of its baseline, its noun phrases drawn as the slot function
-- | given draws them.
complementContinuations
  ∷ Role → (NounPhrase → Slot) → Maybe Complement → Array Continuation
complementContinuations role nounSlot = maybe [] continuation
  where
  continuation complement =
    [ { divider: Complement role
      , slot: attributePart role nounSlot (complementAttribute complement)
      }
    ]

-- | An attribute's slot, or a fork of attributes that opens after the
-- | divider, sharing nothing.
attributePart ∷ Role → (NounPhrase → Slot) → Compound Attribute → Part
attributePart role nounSlot attributes = case attributes of
  Single attribute → Plain (attributeSlot nounSlot attribute)
  Coordinated coordinated → Forked (attributesFork role nounSlot coordinated)

-- | Attributes as a fork that opens after the divider, sharing nothing.
attributesFork ∷ Role → (NounPhrase → Slot) → Coordinated Attribute → Fork
attributesFork role nounSlot coordinated =
  { role
  , joinerRole: Connector
  , sides: Opening
  , first: alone coordinated.first
  , rest: map gapOf coordinated.rest
  , correlative: coordinated.correlative
  , shared: []
  }
  where
  alone ∷ Attribute → Conjunct
  alone attribute = { first: attributeSlot nounSlot attribute, rest: [] }
  gapOf gap = { joiner: joinerLabel gap.joiner, conjunct: alone gap.item }

-- | A noun phrase's slot, or an adjective's.
attributeSlot ∷ (NounPhrase → Slot) → Attribute → Slot
attributeSlot nounSlot attribute = case attribute of
  NounAttribute phrase → nounSlot phrase
  AdjectiveAttribute adjective → adjectiveSlot adjective

-- | The adjective on the line, its adverbs on `Secondary` slants below it.
adjectiveSlot ∷ AdjectivePhrase → Slot
adjectiveSlot (AdjectivePhrase adjective) =
  { words: NonEmptyArray.singleton adjective.word
  , branches: adverbBranch Secondary <$> adjective.modifiers
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }
