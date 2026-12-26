-- | The notation rules for an appositive (notation reference 2.17) and
-- | for a gap's label, which a fork and coordinated modifiers share.
-- |
-- | A simple appositive is its head's label and its modifiers' branches
-- | (P2-T05 ruling 4). A compound one is a fork in its noun's role with a
-- | `Connector` joiner, each conjunct a slot of its own with its
-- | modifiers, the modifiers the conjuncts share hanging from its merged
-- | segment, and no correlative (P2-T05b rulings 4 and 5). On a noun that
-- | closes into its divider, a subject, it opens and closes again, so
-- | that the line runs on from its closing apex; on any other, an object
-- | at the end of its line, it only opens.
module Features.Notation.Appositives
  ( joinerLabel
  , forkJoinerLabel
  , appositionOf
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Domain.Diagram
  ( Port(..)
  , Apposition(..)
  , Branch
  , Conjunct
  , Fork
  , Role(..)
  , Sides(..)
  , SlotAppositive
  , closes
  )
import Domain.Grammar.Coordination (Joiner(..))
import Domain.Grammar.Head (headLabel)
import Domain.Grammar.Modifier
  ( Appositive(..)
  , AppositivePhrase
  , CompoundAppositive
  , NounModifier
  )

-- | A written conjunction as written; an understood one in parentheses
-- | (owner decision 8).
joinerLabel ∷ Joiner → String
joinerLabel joiner = case joiner of
  Conjunction word → word
  Understood word → "(" <> word <> ")"

-- | A fork that only closes marks an understood conjunction with x.
-- | A fork that opens writes the understood word in parentheses.
forkJoinerLabel ∷ Sides → Joiner → String
forkJoinerLabel Closing (Understood _) = "x"
forkJoinerLabel _ joiner = joinerLabel joiner

-- | The appositive of a noun drawn in the role given, whose part meets
-- | its line on the sides given, each modifier hung by the function
-- | given.
appositionOf
  ∷ (NounModifier → Branch) → Role → Sides → Appositive → Apposition
appositionOf branchOf role sides appositive = case appositive of
  SimpleAppositive simple → SimpleApposition (simpleOf branchOf simple)
  CompoundAppositive compound →
    CompoundApposition (forkOf branchOf role sides compound)

simpleOf ∷ (NounModifier → Branch) → AppositivePhrase → SlotAppositive
simpleOf branchOf appositive =
  { words: NonEmptyArray.singleton (headLabel appositive.head)
  , branches: branchOf <$> appositive.modifiers
  }

-- | The compound appositive as a fork in the noun's role.
forkOf
  ∷ (NounModifier → Branch) → Role → Sides → CompoundAppositive → Fork
forkOf branchOf role sides compound =
  { role
  , joinerRole: Connector
  , sides: if closes sides then OpeningAndClosing else Opening
  , first: conjunctOf branchOf compound.first
  , rest: map gapOf compound.rest
  , correlative: Nothing
  , shared: branchOf <$> compound.shared
  }
  where
  gapOf gap =
    { joiner: joinerLabel gap.joiner, conjunct: conjunctOf branchOf gap.item }

-- | A conjunct of one noun phrase: its head's label and its modifiers.
conjunctOf ∷ (NounModifier → Branch) → AppositivePhrase → Conjunct
conjunctOf branchOf phrase =
  { first:
      { words: NonEmptyArray.singleton (headLabel phrase.head)
      , branches: branchOf <$> phrase.modifiers
      , appositive: Nothing
      , clauses: []
      , port: NoPort
      }
  , rest: []
  }
