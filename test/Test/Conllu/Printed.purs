-- | A parse as the round trip prints it (P2-T06b ruling 4), before its
-- | words are numbered: each word with its part of speech, its relation,
-- | whether it is shared across the coordination its head opens, and its
-- | dependents before and after it, in sentence order. Numbering it gives
-- | CoNLL-U rows with a complete enhanced graph: every row's basic edge,
-- | each shared dependent's edges to every later conjunct, and each later
-- | conjunct's edge to the first conjunct's head. Written in the test,
-- | apart from the mapper.
module Test.Conllu.Printed
  ( Printed(..)
  , ItemPrinter
  , leaf
  , coordinationItem
  , withDependents
  , conllu
  , formsOf
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (foldl, sum)
import Data.String (joinWith)
import Data.Tuple (Tuple(..), fst)
import Domain.Grammar.Coordination (Coordinated, Joiner(..))

newtype Printed = Printed
  { form ∷ String
  , upos ∷ String
  , relation ∷ String
  , shared ∷ Boolean
  , before ∷ Array Printed
  , after ∷ Array Printed
  }

-- | How an item of a coordination is printed: with its relation, and
-- | what stands before and after its own dependents.
type ItemPrinter a = String → Array Printed → Array Printed → a → Printed

-- | A word with no dependents, its own head's.
leaf ∷ String → String → String → Printed
leaf form upos relation =
  Printed { form, upos, relation, shared: false, before: [], after: [] }

-- | A coordination: its first item heads the correlative, the shared
-- | words, marked shared, and the later items, each after its written
-- | joiner.
coordinationItem
  ∷ ∀ a
  . ItemPrinter a
  → String
  → Array Printed
  → Array Printed
  → Coordinated a
  → { before ∷ Array Printed, after ∷ Array Printed }
  → Printed
coordinationItem item relation before after coordinated shared =
  item relation
    (before <> correlative <> map markShared shared.before)
    ( map gapItem (NonEmptyArray.toArray coordinated.rest)
        <> map markShared shared.after
        <> after
    )
    coordinated.first
  where
  correlative = Array.fromFoldable (map preconjunction coordinated.correlative)
  preconjunction word = leaf word "CCONJ" "cc:preconj"
  gapItem gap = item "conj" (joinerWords gap.joiner) [] gap.item

joinerWords ∷ Joiner → Array Printed
joinerWords joiner = case joiner of
  Conjunction word → [ leaf word "CCONJ" "cc" ]
  Understood _ → []

markShared ∷ Printed → Printed
markShared (Printed word) = Printed word { shared = true }

-- | The word with the given dependents before and after its own.
withDependents ∷ Printed → Array Printed → Array Printed → Printed
withDependents (Printed word) before after = Printed word
  { before = before <> word.before, after = word.after <> after }

-- | A word numbered, with its head's ID and the extra enhanced edges.
type PrintedRow =
  { id ∷ Int
  , form ∷ String
  , upos ∷ String
  , head ∷ Int
  , relation ∷ String
  , extra ∷ Array (Tuple Int String)
  }

-- | Where a word stands: its head's ID and relation, its head's head's
-- | ID, and the IDs of the later conjuncts its head opens.
type Place =
  { head ∷ Int, headRelation ∷ String, headHead ∷ Int, later ∷ Array Int }

-- | Rows numbered so far, and the next free number.
type Numbering = { rows ∷ Array PrintedRow, next ∷ Int }

conjunctRelation ∷ String
conjunctRelation = "conj"

-- | The forms in sentence order.
formsOf ∷ Printed → Array String
formsOf (Printed word) = Array.concatMap formsOf word.before
  <> [ word.form ]
  <> Array.concatMap formsOf word.after

-- | The CoNLL-U text of the tree the root heads.
conllu ∷ Printed → String
conllu root =
  joinWith "\n"
    ([ "# text = " <> joinWith " " (formsOf root) ] <> map rowText rows)
    <> "\n"
  where
  rows = Array.sortWith _.id (numbered rootPlace 1 root).rows
  rootPlace = { head: 0, headRelation: "", headHead: 0, later: [] }

-- | The word's rows and those of its dependents, numbered from `first`.
numbered ∷ Place → Int → Printed → Numbering
numbered place first (Printed word) =
  { rows: beforeDone.rows <> [ rowOf ] <> afterDone.rows
  , next: afterDone.next
  }
  where
  self = first + totalSize word.before
  childPlace =
    { head: self
    , headRelation: word.relation
    , headHead: place.head
    , later: laterConjunctIds (self + 1) word.after
    }
  beforeDone = foldl (numberedAfter childPlace) { rows: [], next: first }
    word.before
  afterDone = foldl (numberedAfter childPlace) { rows: [], next: self + 1 }
    word.after
  rowOf =
    { id: self
    , form: word.form
    , upos: word.upos
    , head: place.head
    , relation: word.relation
    , extra: extraEdges place word.relation word.shared
    }

-- | The rows so far, then the child's, numbered after them.
numberedAfter ∷ Place → Numbering → Printed → Numbering
numberedAfter place done child =
  { rows: done.rows <> placed.rows, next: placed.next }
  where
  placed = numbered place done.next child

-- | The edges beyond the basic one: a shared word's to each later
-- | conjunct, and a later conjunct's to its first conjunct's head.
extraEdges ∷ Place → String → Boolean → Array (Tuple Int String)
extraEdges place relation shared = sharedEdges <> conjunctEdge
  where
  sharedEdges = if shared then map (flip Tuple relation) place.later else []
  conjunctEdge
    | relation == conjunctRelation =
        [ Tuple place.headHead place.headRelation ]
    | otherwise = []

-- | The IDs of the `conj` dependents among those after a word, numbered
-- | from `first`.
laterConjunctIds ∷ Int → Array Printed → Array Int
laterConjunctIds first after = (foldl step { ids: [], next: first } after).ids
  where
  step done item =
    { ids: done.ids <> conjunctIdAt done.next item
    , next: done.next + sizeOf item
    }

-- | The word's ID, numbered from `start`, if it is a later conjunct.
conjunctIdAt ∷ Int → Printed → Array Int
conjunctIdAt start printed@(Printed word)
  | word.relation == conjunctRelation = [ idFrom start printed ]
  | otherwise = []

-- | The word's ID, its tree numbered from `start`.
idFrom ∷ Int → Printed → Int
idFrom start (Printed word) = start + totalSize word.before

-- | How many words the tree holds.
sizeOf ∷ Printed → Int
sizeOf (Printed word) = 1 + totalSize word.before + totalSize word.after

totalSize ∷ Array Printed → Int
totalSize items = sum (map sizeOf items)

rowText ∷ PrintedRow → String
rowText row = joinWith "\t"
  [ show row.id
  , row.form
  , "_"
  , row.upos
  , "_"
  , "_"
  , show row.head
  , row.relation
  , depsOf row
  , "_"
  ]

-- | The basic edge and the extra ones, by head ID.
depsOf ∷ PrintedRow → String
depsOf row = joinWith "|" (map edgeText edges)
  where
  edges = Array.sortWith fst
    (Array.nub ([ Tuple row.head row.relation ] <> row.extra))
  edgeText (Tuple head relation) = show head <> ":" <> relation
