-- | Diagrams with words of 1 to 30 code points, so that a long modifier
-- | sits beside a short neighboring slot, and with every role
-- | assignment: the baseline, each divider and each slant takes any of
-- | `Primary`, `Secondary` and `Connector`, which notation never
-- | produces; and diagrams whose slants carry dependents (notation
-- | reference 2.7). Layout takes a diagram, so these skip the grammar.
module Test.LayoutGenerators
  ( genLongDiagram
  , genLongWord
  , genInkedWord
  , genNestedDiagram
  , deepest
  , mostDependents
  , levelsBelow
  , widestBelow
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (maximum)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.String.CodeUnits (fromCharArray)
import Data.Tuple (Tuple(..))
import Domain.Diagram
  ( Port(..)
  , Branch(..)
  , Continuation
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Role(..)
  , Slot
  )
import Test.QuickCheck.Gen
  ( Gen
  , chooseInt
  , elements
  , frequency
  , oneOf
  , vectorOf
  )

-- | A word of 1 to 30 letters. The seeds other generated checks pin
-- | (`Test.RelativeRegression`) depend on these five letters.
genLongWord ∷ Gen String
genLongWord = wordOf (NonEmptyArray.cons' 'a' [ 'M', 'x', 'é', 'W' ])

-- | A word of 1 to 30 letters, among them "g" and "y", which descend in
-- | EB Garamond, so that words cross the lines below them (G4b).
genInkedWord ∷ Gen String
genInkedWord =
  wordOf (NonEmptyArray.cons' 'a' [ 'M', 'x', 'é', 'W', 'g', 'y' ])

-- | A word of 1 to 30 of the letters given.
wordOf ∷ NonEmptyArray Char → Gen String
wordOf letters = do
  length ← oneOf (NonEmptyArray.cons' (chooseInt 1 3) [ chooseInt 1 30 ])
  fromCharArray <$> vectorOf length (elements letters)

-- | Any of the three roles.
genRole ∷ Gen Role
genRole = elements (NonEmptyArray.cons' Primary [ Secondary, Connector ])

-- | A subject, a verb and, half the time, an object, on a baseline of
-- | any role.
genLongDiagram ∷ Gen Diagram
genLongDiagram =
  diagramOf <$> genRole <*> genSlot <*> genVerb <*> genObjects
  where
  diagramOf role subject verb objects = ClauseDiagram
    { role, first: Plain subject, rest: [ verb ] <> objects }
  genVerb = continuationOf SubjectPredicate <$> genRole <*> genSlot
  genObjects = oneOf
    (NonEmptyArray.cons' (pure []) [ pure <$> genObject ])

genObject ∷ Gen Continuation
genObject = continuationOf DirectObject <$> genRole <*> genSlot

-- | A slot after a divider of the given kind and role.
continuationOf ∷ (Role → Divider) → Role → Slot → Continuation
continuationOf kind role slot = { divider: kind role, slot: Plain slot }

-- | One to three words and zero to three slants, each of any role.
genSlot ∷ Gen Slot
genSlot = slotOf <$> genWords <*> genBranches
  where
  slotOf words branches =
    { words, branches, appositive: Nothing, clauses: [], port: NoPort }
  genWords = do
    count ← chooseInt 1 3
    NonEmptyArray.cons' <$> genLongWord <*> vectorOf (count - 1) genLongWord
  genBranches = do
    count ← chooseInt 0 3
    vectorOf count genSlant
  genSlant = slantOf <$> genRole <*> genLongWord
  slantOf role word = Slant { role, word, dependents: [] }

-- | The most levels of dependents below a slot's slant, and the most
-- | dependents of one principal, that `genNestedDiagram` makes.
deepest ∷ Int
deepest = 4

mostDependents ∷ Int
mostDependents = 3

-- | As `genLongDiagram`, with each slant carrying dependents, each of any
-- | role: chains up to `deepest` levels below the slot's slant, and up to
-- | `mostDependents` dependents on one principal.
genNestedDiagram ∷ Gen Diagram
genNestedDiagram = diagramOf <$> genRole <*> genNestedSlot <*> genVerb
  <*> genObjects
  where
  diagramOf role subject verb objects = ClauseDiagram
    { role, first: Plain subject, rest: [ verb ] <> objects }
  genVerb = continuationOf SubjectPredicate <$> genRole <*> genNestedSlot
  genObjects = oneOf
    (NonEmptyArray.cons' (pure []) [ pure <$> genNestedObject ])
  genNestedObject =
    continuationOf DirectObject <$> genRole <*> genNestedSlot

genNestedSlot ∷ Gen Slot
genNestedSlot = slotOf <$> genLongWord <*> genBranches
  where
  slotOf word branches =
    { words: NonEmptyArray.singleton word
    , branches
    , appositive: Nothing
    , clauses: []
    , port: NoPort
    }
  genBranches = chooseInt 0 mostDependents
    >>= flip vectorOf (genNestedBranch deepest)

-- | A slant of any role and word, with up to `levels` levels of
-- | dependents below it; it has none three times in five.
genNestedBranch ∷ Int → Gen Branch
genNestedBranch levels = slantOf <$> genRole <*> genLongWord <*> genDependents
  where
  slantOf role word dependents = Slant { role, word, dependents }
  genDependents
    | levels <= 0 = pure []
    | otherwise = noneOrSome below
  below = levels - 1
  noneOrSome fewer = frequency
    ( NonEmptyArray.cons' (Tuple 3.0 (pure []))
        [ Tuple 2.0 (someDependents fewer) ]
    )
  someDependents fewer = chooseInt 1 mostDependents
    >>= flip vectorOf (genNestedBranch fewer)

-- | How many levels of dependents hang below the slant.
levelsBelow ∷ Branch → Int
levelsBelow branch = maybe 0 (add 1)
  (maximum (map levelsBelow (hungFrom branch)))

-- | The most dependents any one principal has.
widestBelow ∷ Branch → Int
widestBelow branch = fromMaybe 0 (maximum counts)
  where
  counts = Array.cons (Array.length (hungFrom branch))
    (map widestBelow (hungFrom branch))

-- | What hangs from the branch's slant by legs: a slant's dependents, a
-- | phrase's adverbs of its preposition and of the whole phrase.
hungFrom ∷ Branch → Array Branch
hungFrom branch = case branch of
  Slant slant → slant.dependents
  Phrase phrase → phrase.dependents <> phrase.phraseDependents
  Coordination _ → []
