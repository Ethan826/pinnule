-- | The notation rules for a modifier drawn on a slant and the slants of
-- | what modifies it (notation reference 2.6 and 2.7): an adjective with
-- | its adverbs, an adverb with its own, to any depth (P2-T02 ruling 3),
-- | and a possessive with its modifiers, drawn as an adjective is (P2-T05
-- | ruling 3); and modifiers joined by conjunctions, side by side (2.13,
-- | P2-T04b ruling 2). `Features.Notation` hangs each from its word's slot.
module Features.Notation.Slants
  ( possessiveBranch
  , adjectiveBranch
  , adverbBranch
  , slant
  , coordinationBranch
  , gapWith
  ) where

import Domain.Diagram (Branch(..), Conjunct, Role(..), Sides)
import Domain.Grammar.Coordination (Coordinated, Joiner)
import Domain.Grammar.Head (headLabel)
import Domain.Grammar.Modifier (AdjectivePhrase(..), AdverbPhrase(..))
import Domain.Grammar.Possessive (Possessive(..), PossessiveModifier(..))
import Features.Notation.Appositives (forkJoinerLabel, joinerLabel)
import Prelude (map, (<$>))

-- | A possessive on a `Secondary` slant, as an adjective is, each of its
-- | modifiers hanging from that slant as a modifier of a modifier, to any
-- | depth (notation reference 2.6 and 2.7, P2-T05 ruling 3).
possessiveBranch ∷ Possessive → Branch
possessiveBranch (Possessive possessive) =
  slant Secondary (headLabel possessive.head)
    (ofPossessive <$> possessive.modifiers)
  where
  ofPossessive modifier = case modifier of
    PossessiveArticle word → slant Secondary word []
    PossessiveAdjective adjective → adjectiveBranch Secondary adjective
    PossessiveNoun word → slant Secondary word []
    NestedPossessive nested → possessiveBranch nested

-- | The adjective's slant in the role given, its adverbs' slants hanging
-- | from it in the same role (P2-T02 ruling 3).
adjectiveBranch ∷ Role → AdjectivePhrase → Branch
adjectiveBranch role (AdjectivePhrase adjective) =
  slant role adjective.word (adverbBranch role <$> adjective.modifiers)

-- | The adverb's slant in the role given, its own adverbs' slants hanging
-- | from it in the same role, to any depth (notation reference 2.7,
-- | P2-T02 ruling 3).
adverbBranch ∷ Role → AdverbPhrase → Branch
adverbBranch role (AdverbPhrase adverb) =
  slant role adverb.word (adverbBranch role <$> adverb.modifiers)

-- | A modifier's word on a slant of the role, and the slants hanging from
-- | it.
slant ∷ Role → String → Array Branch → Branch
slant role word dependents = Slant { role, word, dependents }

-- | Coordinated modifiers as one branch: each conjunct the branch it
-- | would be alone, on a `Secondary` slant, the line crossing them
-- | `Connector`, each gap labeled as a fork's is (P2-T04b ruling 2).
coordinationBranch ∷ ∀ a. (a → Branch) → Coordinated a → Branch
coordinationBranch branchOf coordinated = Coordination
  { role: Secondary
  , joinerRole: Connector
  , first: branchOf coordinated.first
  , rest: map gapOf coordinated.rest
  }
  where
  gapOf gap = { joiner: joinerLabel gap.joiner, branch: branchOf gap.item }

-- | A gap's label and the conjunct after it.
gapWith
  ∷ ∀ a
  . Sides
  → (a → Conjunct)
  → { joiner ∷ Joiner, item ∷ a }
  → { joiner ∷ String, conjunct ∷ Conjunct }
gapWith sides conjunctOf gap =
  { joiner: forkJoinerLabel sides gap.joiner, conjunct: conjunctOf gap.item }
