-- | A coordination in the parse (P2-T06b rulings 1 and 2): a word with
-- | `conj` children is its first conjunct, and its conjuncts are it and
-- | those children, in sentence order. Each later conjunct's own `conj`
-- | children, a coordination nested in it, are refused, and so is a later
-- | conjunct that cannot take the first conjunct's role: one with a
-- | preposition where the role is not a phrase's, and, in a noun's or a
-- | modifier's role, a verb or an auxiliary, which would head a clause
-- | (Phase 3; review 1 F3). The joiners and the correlative are
-- | `Features.FromDependencies.Joiners`'; a word below one is refused at
-- | itself, as the grammar has no place for it (review 1 F1).
-- |
-- | Where the coordination has a slot for shared dependents, each
-- | dependent its conjuncts may share is noted
-- | (`Features.FromDependencies.Candidate`), and the tree's reading says
-- | whether it is shared or the conjunct's own.
module Features.FromDependencies.Coordinations
  ( Conjunct
  , Gap
  , Coordination
  , Kind
  , laterConjuncts
  , coordinationOf
  , coordinatedWith
  , uncorrelated
  , nominalKind
  , modifierKind
  , phraseKind
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), maybe)
import Data.Foldable (traverse_)
import Data.Traversable (traverse)
import Domain.Grammar.Coordination (Coordinated, Joiner)
import Features.FromDependencies.Candidate (Slot, candidatesIn)
import Features.FromDependencies.Joiners (correlativeAmong, joinedBy)
import Features.FromDependencies.Mapped (Mapped, noted, refusedPending)
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Refusal (RefusalKind(..))
import Features.FromDependencies.Relations
  ( conjunct
  , coordinator
  , preconjunct
  , verbal
  )
import Features.FromDependencies.Role (Role(..), roleOf)
import Features.FromDependencies.Rules
  ( childless
  , hasCase
  , hasRelation
  , refusalAt
  , unreadEach
  , unreadNode
  , without
  )
import Features.FromDependencies.Tree
  ( Tree
  , childrenOf
  , isShared
  )

-- | A conjunct and its own children: what coordinates it and what this
-- | reading shares taken away.
type Conjunct = { node ∷ Node, children ∷ Array Node }

-- | A later conjunct, the joiner before it, and whether it can take the
-- | first conjunct's role.
type Gap = { joiner ∷ Joiner, conjunct ∷ Conjunct, fits ∷ Boolean }

-- | The coordination as this reading has it: its conjuncts, the
-- | correlative, the dependents shared, and what it refuses and notes.
type Coordination =
  { first ∷ Conjunct
  , rest ∷ NonEmptyArray Gap
  , correlative ∷ Maybe Node
  , shared ∷ Array Node
  , checks ∷ Mapped Unit
  }

-- | What a kind of coordination allows: whether a later conjunct can take
-- | the first conjunct's role, and, where it has a slot for shared
-- | dependents, whether a conjunct's dependent may fill it.
type Kind =
  { fits ∷ Node → Boolean
  , slot ∷ Maybe Slot
  }

-- | The first conjunct's children split: its correlative, any further
-- | `cc:preconj`, and the rest.
type Opening =
  { correlative ∷ Maybe Node, extra ∷ Array Node, rest ∷ Array Node }

-- | The children split: the later conjuncts, if any, and the rest.
laterConjuncts
  ∷ Array Node → { later ∷ Maybe (NonEmptyArray Node), rest ∷ Array Node }
laterConjuncts children =
  { later: NonEmptyArray.fromArray sorted.yes, rest: sorted.no }
  where
  sorted = Array.partition (hasRelation conjunct) children

-- | The coordination whose first conjunct is the node, with the children
-- | of it given (its `conj` children taken away) and its later conjuncts.
coordinationOf
  ∷ Tree → Kind → Node → Array Node → NonEmptyArray Node → Coordination
coordinationOf tree kind first firstChildren later =
  { first: ownOf { node: first, children: opening.rest }
  , rest: NonEmptyArray.zipWith gapOf joined.joiners later
  , correlative: opening.correlative
  , shared: Array.filter (isShared tree) (map _.node candidates)
  , checks: unreadEach (joined.extra <> nested <> opening.extra)
      <* traverse_ (childless tree) joining
      <* noted candidates
  }
  where
  joining = joined.chosen <> Array.fromFoldable opening.correlative
  joined = joinedBy tree later
  opening = openingOf first joined.written firstChildren
  nested = Array.concatMap (nestedIn tree) (NonEmptyArray.toArray later)
  candidates = candidatesIn tree kind.slot first later
    ( Array.cons { node: first, children: opening.rest }
        (map (laterConjunct tree) (NonEmptyArray.toArray later))
    )
  ownOf owner =
    owner { children = Array.filter (not <<< isShared tree) owner.children }
  gapOf joiner node =
    { joiner, conjunct: ownOf (laterConjunct tree node), fits: kind.fits node }

-- | The coordination's items read by the function, its correlative's
-- | label, and what it refuses and notes; a later conjunct that cannot
-- | take the first's role refused at itself.
coordinatedWith
  ∷ ∀ a. (Conjunct → Mapped a) → Coordination → Mapped (Coordinated a)
coordinatedWith read coordination = ado
  _ ← coordination.checks
  first ← read coordination.first
  rest ← traverse gapRead coordination.rest
  in { first, rest, correlative: map _.label coordination.correlative }
  where
  gapRead gap = map (itemAfter gap.joiner) (readIfFits gap)
  readIfFits gap
    | gap.fits = read gap.conjunct
    | otherwise = unreadNode gap.conjunct.node
  itemAfter joiner item = { joiner, item }

-- | The coordination read with no correlative, which a coordination of
-- | modifiers, phrases or appositives does not draw: one is refused at
-- | its word.
uncorrelated
  ∷ ∀ a. (Conjunct → Mapped a) → Coordination → Mapped (Coordinated a)
uncorrelated read coordination = ado
  coordinated ← coordinatedWith read coordination
  _ ← maybe (pure unit) correlativeRefused coordination.correlative
  in coordinated { correlative = Nothing }

-- | A coordination of noun phrases: a later conjunct with a preposition
-- | or a verb's tag cannot be one, and any dependent may fill the shared
-- | slot, read as a noun's modifier there and on its conjunct alike.
nominalKind ∷ Tree → Kind
nominalKind tree =
  { fits: not <<< hasCase tree && not <<< isVerbal
  , slot: Just { takes: anyDependent, roleIn: const NounModifierRole }
  }
  where
  anyDependent _ _ = true

-- | A coordination of modifiers: no later conjunct with a preposition or
-- | a verb's tag, and no shared slot.
modifierKind ∷ Tree → Kind
modifierKind tree =
  { fits: not <<< hasCase tree && not <<< isVerbal, slot: Nothing }

-- | A coordination of whole phrases: each later conjunct has its own
-- | preposition and an object with no verb's tag, and there is no shared
-- | slot.
phraseKind ∷ Tree → Kind
phraseKind tree = { fits: hasCase tree && not <<< isVerbal, slot: Nothing }

-- | Whether the node is tagged a verb or an auxiliary.
isVerbal ∷ Node → Boolean
isVerbal node = Array.elem node.upos verbal

-- | The first conjunct's children split, given the conjunctions written.
openingOf ∷ Node → Array String → Array Node → Opening
openingOf first written children =
  { correlative
  , extra
  , rest: without (Array.fromFoldable correlative <> extra) children
  }
  where
  correlative = correlativeAmong first written children
  extra = Array.filter (hasRelation preconjunct)
    (without (Array.fromFoldable correlative) children)

-- | A later conjunct with its children but its `cc` and `conj` ones.
laterConjunct ∷ Tree → Node → Conjunct
laterConjunct tree node =
  { node
  , children: without (nestedIn tree node)
      (Array.filter (not <<< hasRelation coordinator) (childrenOf tree node))
  }

-- | A later conjunct's `conj` children: a coordination nested in it.
nestedIn ∷ Tree → Node → Array Node
nestedIn tree node =
  Array.filter (hasRelation conjunct) (childrenOf tree node)

correlativeRefused ∷ Node → Mapped Unit
correlativeRefused node = refusedPending
  ( refusalAt UnsupportedRelation node
      ( show node.label <> " is a correlative on a coordination that "
          <> "Phase 2 draws without one"
      )
  )
  [ { role: roleOf node, node } ]
