-- | The slow tier in four parts (CI-1). `test/fixtures/slow-tests.txt`
-- | lists every slow test, one a line, as its part, a tab and its full
-- | name: its describes' names and its own, joined by " » ". From that list,
-- | the spec and a part, `partNames` gives the names the part runs, or
-- | refuses. It refuses every part alike when the list or the spec is
-- | wrong, so a test added, renamed or deleted without a change to the
-- | list stops every part, by name. A fault in the list itself stops the
-- | check there, since the list cannot then say what runs.
module Test.SlowParts
  ( Part
  , keepNamed
  , listPath
  , namesFile
  , partFrom
  , partLabel
  , partNames
  , parts
  , pendingRefusal
  , specNames
  , specTrees
  , treeNames
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Foldable (fold, foldMap)
import Data.Maybe (Maybe(..), isJust, isNothing, maybe)
import Data.String (Pattern(..), joinWith, split)
import Data.String as String
import Data.Tuple (snd)
import Data.Tuple.Nested ((/\))
import Effect.Aff (Aff)
import Test.Spec (Spec, SpecTree, collect)
import Test.Spec.Result (Result(..))
import Test.Spec.Tree
  ( Path
  , Tree(..)
  , annotatedWithPaths
  , filterTrees
  , mapTreeAnnotations
  , parentSuiteName
  )
import Test.Timing (Results)

-- | One of the four parts of the slow tier, known by its label.
newtype Part = Part String

derive instance Eq Part

-- | A line of the list: a part's label and a test's full name.
type Entry = { part ∷ String, name ∷ String }

-- | Where the list is, from the repository's root.
listPath ∷ String
listPath = "test/fixtures/slow-tests.txt"

-- | The four parts, in order.
parts ∷ Array Part
parts = map Part labels

labels ∷ Array String
labels = [ "1", "2", "3", "4" ]

-- | The part a value names: exactly one of the four labels, nothing else.
partFrom ∷ String → Maybe Part
partFrom text = map Part (Array.find (eq text) labels)

partLabel ∷ Part → String
partLabel (Part label) = label

-- | The names the part runs, in the list's order, or every refusal.
partNames
  ∷ String → Part → Spec Unit → Either (Array String) (Array String)
partNames list (Part label) spec = case listFaults list entries of
  [] → chosen specFaults
  faults → Left faults
  where
  entries = entriesOf list
  specFaults = treeFaults entries (specNames spec)
  inPart = map _.name (Array.filter (eq label <<< _.part) entries)
  chosen faults
    | Array.null faults = Right inPart
    | otherwise = Left faults

-- | The spec's trees, as the runner collects them. A Spec builds them in
-- | Identity, which holds one value, and `fold` takes it out.
specTrees ∷ Spec Unit → Array (SpecTree Aff Unit)
specTrees spec = fold (collect spec)

-- | The full name of every test in the spec, in the spec's order.
specNames ∷ Spec Unit → Array String
specNames spec = treeNames (specTrees spec)

-- | The full name of every test in the trees, in their order.
treeNames ∷ ∀ c a. Array (Tree String c a) → Array String
treeNames = namesWhere (const true)

-- | The trees with only the tests the names give, each known by its full
-- | name; a describe left with no test goes too.
keepNamed
  ∷ ∀ c a. Array String → Array (Tree String c a) → Array (Tree String c a)
keepNamed names trees =
  map (mapTreeAnnotations snd) (filterTrees named (annotatedWithPaths trees))
  where
  named (path /\ name) _ = Array.elem (fullName path name) names

-- | What a part writes as run: the tests that ran and passed, one a line,
-- | each ended by a newline. A pending test, a failed one and one the run
-- | stopped before are not written.
namesFile ∷ Results → String
namesFile results = foldMap (_ <> "\n") (namesWhere passed results)
  where
  passed result = case result of
    Just (Success _ _) → true
    _ → false

-- | The refusal of a run with pending tests, which a part may not have.
pendingRefusal ∷ Results → Maybe String
pendingRefusal results =
  map refusal (NonEmptyArray.fromArray (namesWhere isNothing results))
  where
  refusal pending = heading <> foldMap indented pending
  heading = "These tests are pending, and a part runs no pending test:\n"
  indented name = "  " <> name <> "\n"

-- | The full names of the tests whose item or result the test accepts.
namesWhere
  ∷ ∀ c a. (Maybe a → Boolean) → Array (Tree String c a) → Array String
namesWhere accepted trees = foldMap leafNames (annotatedWithPaths trees)
  where
  leafNames (Node _ children) = foldMap leafNames children
  leafNames (Leaf (path /\ name) item)
    | accepted item = [ fullName path name ]
    | otherwise = []

-- | A test's describes' names and its own, as the console reporter joins
-- | them; a describe that only cleans up has no name.
fullName ∷ Path → String → String
fullName path name = joinWith " » " (parentSuiteName path <> [ name ])

-- | Each line of the list that reads as a part, a tab and a name.
entriesOf ∷ String → Array Entry
entriesOf list = Array.mapMaybe entryOf (linesOf list)

entryOf ∷ String → Maybe Entry
entryOf line = case split (Pattern "\t") line of
  [ part, name ] → namedEntry part name
  _ → Nothing

namedEntry ∷ String → String → Maybe Entry
namedEntry _ "" = Nothing
namedEntry part name = Just { part, name }

-- | The list's lines, without the empty text after its final newline.
linesOf ∷ String → Array String
linesOf list = case Array.unsnoc pieces of
  Just { init, last: "" } → init
  _ → pieces
  where
  pieces = split (Pattern "\n") list

-- | Faults of the list alone: its lines, its parts and its names.
listFaults ∷ String → Array Entry → Array String
listFaults list entries = newlineFault list
  <> fold (Array.mapWithIndex lineFaults (linesOf list))
  <> map listedTwice (duplicates (map _.name entries))
  <> foldMap (emptyPart entries) labels

newlineFault ∷ String → Array String
newlineFault list
  | list == "" || isJust (String.stripSuffix (Pattern "\n") list) = []
  | otherwise = [ "the list does not end in a newline" ]

lineFaults ∷ Int → String → Array String
lineFaults index line = maybe [ malformed ] partFault (entryOf line)
  where
  lineName = "line " <> show (index + 1) <> " of the list"
  malformed = lineName <> " is not a part, a tab and a name: " <> show line
  partFault entry
    | Array.elem entry.part labels = []
    | otherwise = [ outside entry ]
  outside entry = lineName <> " gives part " <> show entry.part
    <> ", not 1 to 4"

listedTwice ∷ String → String
listedTwice name = "the list gives " <> name <> " more than once"

emptyPart ∷ Array Entry → String → Array String
emptyPart entries label
  | Array.any (eq label <<< _.part) entries = []
  | otherwise = [ noTest label ]

noTest ∷ String → String
noTest label = "the list gives part " <> label <> " no test"

-- | Faults of the spec against a list with none of its own.
treeFaults ∷ Array Entry → Array String → Array String
treeFaults entries names =
  map namedTwice (duplicates names)
    <> map unlisted (Array.filter (not <<< isListed) (Array.nub names))
    <> map absent (Array.filter (not <<< inSpec) listed)
  where
  listed = map _.name entries
  isListed name = Array.elem name listed
  inSpec name = Array.elem name names
  namedTwice name = "the spec has more than one test named " <> name
  unlisted name = "the spec has " <> name <> ", which the list does not hold"
  absent name = "the list gives " <> name <> ", which is not in the spec"

-- | Each text that occurs more than once, once, in sorted order.
duplicates ∷ Array String → Array String
duplicates texts = map NonEmptyArray.head
  (Array.filter repeated (Array.group (Array.sort texts)))
  where
  repeated group = NonEmptyArray.length group > 1
