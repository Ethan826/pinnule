-- | Diagrams of the Phase 1 slice with words of 1 to 30 code points, so
-- | that a long modifier sits beside a short neighbouring slot. Layout
-- | takes a diagram, so these skip the grammar.
module Test.LayoutGenerators (genLongDiagram, genLongWord) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.String.CodeUnits (fromCharArray)
import Domain.Diagram
  ( Branch(..)
  , Continuation
  , Diagram(..)
  , Divider(..)
  , Role(..)
  , Slot
  )
import Test.QuickCheck.Gen (Gen, chooseInt, elements, oneOf, vectorOf)

-- | A word of 1 to 30 letters.
genLongWord ∷ Gen String
genLongWord = do
  length ← oneOf (NonEmptyArray.cons' (chooseInt 1 3) [ chooseInt 1 30 ])
  fromCharArray <$> vectorOf length genLetter
  where
  genLetter = elements (NonEmptyArray.cons' 'a' [ 'M', 'x', 'é', 'W' ])

-- | A subject, a verb and, half the time, an object.
genLongDiagram ∷ Gen Diagram
genLongDiagram = diagramOf <$> genSlot <*> genSlot <*> genObjects
  where
  diagramOf subject verb objects = ClauseDiagram
    { role: Primary
    , first: subject
    , rest: [ { divider: SubjectPredicate Primary, slot: verb } ] <> objects
    }
  genObjects = oneOf
    (NonEmptyArray.cons' (pure []) [ pure <$> genObject ])

genObject ∷ Gen Continuation
genObject = { divider: DirectObject Primary, slot: _ } <$> genSlot

-- | One to three words and zero to three slants.
genSlot ∷ Gen Slot
genSlot = slotOf <$> genWords <*> genBranches
  where
  slotOf words branches = { words, branches }
  genWords = do
    count ← chooseInt 1 3
    NonEmptyArray.cons' <$> genLongWord <*> vectorOf (count - 1) genLongWord
  genBranches = do
    count ← chooseInt 0 3
    vectorOf count (slantOf <$> genLongWord)
  slantOf word = Slant { role: Secondary, word }
