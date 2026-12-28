-- | Coordination: two or more items of one kind joined by conjunctions
-- | (Phase 2 design, "The grammar AST"; P2-T04 ruling 2), as Grammatical
-- | Framework's resource grammar joins noun phrases (`ConjNP`), adapted
-- | with a joiner in each gap and an optional correlative. A compound is
-- | one item or a coordination; a coordination's items are never
-- | themselves compound, so a fork never stands directly in a fork.
module Domain.Grammar.Coordination
  ( Joiner(..)
  , Coordinated
  , Compound(..)
  , CompoundFailure(..)
  , CompoundErrors
  , compoundItems
  , mapCompound
  , compoundWords
  , coordinatedItems
  , coordinatedWords
  , joinerWord
  , compoundFailurePath
  , refusedCompound
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe, maybe)
import Data.Variant (Variant, inj)
import Type.Proxy (Proxy(..))

-- | What joins two neighboring items of a coordination.
data Joiner
  -- | A conjunction written in the sentence: "and" in "Both friend and foe
  -- | applauded." It is written in its gap beside the fork's dashed joiner
  -- | (notation reference, section 2.13).
  = Conjunction String
  -- | A conjunction the sentence leaves out, which the analysis names:
  -- | "and" between "wives" and "sisters" in "Anxious wives, sisters, and
  -- | mothers wait for the news." It is drawn as "x", as the *Key* prints
  -- | it (owner, 2026-12-16), and is not a written word.
  | Understood String

derive instance Eq Joiner

instance Show Joiner where
  show joiner = case joiner of
    Conjunction word → shownWith "Conjunction" (show word)
    Understood word → shownWith "Understood" (show word)

-- | Two or more items in source order.
-- |
-- | - `first`: the first item: "friend" in "Both friend and foe
-- |   applauded." It stands on the fork's top line (notation reference,
-- |   section 2.13).
-- | - `rest`: each later item with the joiner in the gap before it: "and"
-- |   and "foe" in the same sentence. One joiner per gap, by construction.
-- | - `correlative`: the first word of a correlative pair, if there is
-- |   one: "Both" in the same sentence. It is written beside the first
-- |   gap's conjunction, joined to it by a short dashed line (section
-- |   2.14).
type Coordinated a =
  { first ∷ a
  , rest ∷ NonEmptyArray { joiner ∷ Joiner, item ∷ a }
  , correlative ∷ Maybe String
  }

-- | One item, or a coordination of two or more.
data Compound a
  -- | A single item: "Love" in "Love conquers." It stands on the line
  -- | as it would with no coordination anywhere (section 2.1).
  = Single a
  -- | A coordination: "James and John" in "James and John study and
  -- | recite grammar and arithmetic." It is drawn as a fork (section
  -- | 2.13).
  | Coordinated (Coordinated a)

derive instance Eq a ⇒ Eq (Compound a)

instance Show a ⇒ Show (Compound a) where
  show compound = case compound of
    Single item → shownWith "Single" (show item)
    Coordinated coordinated → shownWith "Coordinated" (show coordinated)

-- | What a compound may not hold, named by its path from the compound's
-- | own place in the format (P2-T04 ruling 1).
data CompoundFailure
  -- | Shared modifiers on a single item, where they would be its own.
  = SharedOnSingle
  -- | A shared object on a predicate of one part.
  | SharedObjectOnSingle
  -- | A shared object beside the part's own object, the part counted from
  -- | 0.
  | SharedObjectBesideOwn Int
  -- | A compound appositive on a conjunct, counted from 0, which no
  -- | source draws (P2-T05b ruling 5).
  | CompoundAppositiveOnConjunct Int

derive instance Eq CompoundFailure

instance Show CompoundFailure where
  show failure = case failure of
    SharedOnSingle → "SharedOnSingle"
    SharedObjectOnSingle → "SharedObjectOnSingle"
    SharedObjectBesideOwn index →
      shownWith "SharedObjectBesideOwn" (show index)
    CompoundAppositiveOnConjunct index →
      shownWith "CompoundAppositiveOnConjunct" (show index)

-- | Every failure found in one compound.
type CompoundErrors r =
  (compoundFailure ∷ NonEmptyArray CompoundFailure | r)

-- | The items in source order.
compoundItems ∷ ∀ a. Compound a → NonEmptyArray a
compoundItems compound = case compound of
  Single item → NonEmptyArray.singleton item
  Coordinated coordinated → coordinatedItems coordinated

-- | The compound with each item changed, its joiners and correlative kept.
mapCompound ∷ ∀ a b. (a → b) → Compound a → Compound b
mapCompound change compound = case compound of
  Single item → Single (change item)
  Coordinated coordinated → Coordinated (changedItems change coordinated)

-- | The written words of a compound, given each item's: the correlative,
-- | then each item with the written joiner before it, in tree order. An
-- | understood joiner is not written, so it is not counted.
compoundWords ∷ ∀ a. (a → Array String) → Compound a → Array String
compoundWords wordsOf compound = case compound of
  Single item → wordsOf item
  Coordinated coordinated → coordinatedWords wordsOf coordinated

-- | The joiner's word, written or understood.
joinerWord ∷ Joiner → String
joinerWord joiner = case joiner of
  Conjunction word → word
  Understood word → word

-- | Where the failure is, from the compound's own path.
compoundFailurePath ∷ CompoundFailure → String
compoundFailurePath failure = case failure of
  SharedOnSingle → "shared"
  SharedObjectOnSingle → "sharedObject"
  SharedObjectBesideOwn index → ownObjectPath index
  CompoundAppositiveOnConjunct index → conjunctAppositivePath index

-- | The value, unless any failure was found.
refusedCompound
  ∷ ∀ r a. a → Array CompoundFailure → Either (Variant (CompoundErrors r)) a
refusedCompound value failures =
  maybe (Right value) refuse (NonEmptyArray.fromArray failures)
  where
  refuse found = Left (inj (Proxy ∷ Proxy "compoundFailure") found)

-- | The items of a coordination in source order.
coordinatedItems ∷ ∀ a. Coordinated a → NonEmptyArray a
coordinatedItems coordinated =
  NonEmptyArray.cons coordinated.first (map _.item coordinated.rest)

-- | The written words of a coordination, given each item's: the
-- | correlative, then each item with the written joiner before it, in
-- | tree order; an understood joiner is not counted.
coordinatedWords ∷ ∀ a. (a → Array String) → Coordinated a → Array String
coordinatedWords wordsOf coordinated =
  Array.fromFoldable coordinated.correlative
    <> wordsOf coordinated.first
    <> Array.concatMap gapWords (NonEmptyArray.toArray coordinated.rest)
  where
  gapWords gap = writtenJoiner gap.joiner <> wordsOf gap.item

-- | The coordination with each item changed, its joiners and correlative
-- | kept.
changedItems ∷ ∀ a b. (a → b) → Coordinated a → Coordinated b
changedItems change coordinated =
  { first: change coordinated.first
  , rest: map changeGap coordinated.rest
  , correlative: coordinated.correlative
  }
  where
  changeGap gap = { joiner: gap.joiner, item: change gap.item }

-- | The path of a part's own object.
ownObjectPath ∷ Int → String
ownObjectPath index = "conjuncts[" <> show index <> "].directObject"

-- | The path of a conjunct's appositive.
conjunctAppositivePath ∷ Int → String
conjunctAppositivePath index = "conjuncts[" <> show index <> "].appositive"

-- | The joiner's word if the sentence writes it.
writtenJoiner ∷ Joiner → Array String
writtenJoiner joiner = case joiner of
  Conjunction word → [ word ]
  Understood _ → []

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
