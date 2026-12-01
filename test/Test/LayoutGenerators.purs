-- | Diagrams of the Phase 1 slice with words of 1 to 30 code points, so
-- | that a long modifier sits beside a short neighbouring slot, and with
-- | every role assignment: the baseline, each divider and each slant
-- | takes any of `Primary`, `Secondary` and `Connector`, which notation
-- | never produces. Layout takes a diagram, so these skip the grammar.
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
    { role, first: subject, rest: [ verb ] <> objects }
  genVerb = continuationOf SubjectPredicate <$> genRole <*> genSlot
  genObjects = oneOf
    (NonEmptyArray.cons' (pure []) [ pure <$> genObject ])

genObject ∷ Gen Continuation
genObject = continuationOf DirectObject <$> genRole <*> genSlot

-- | A slot after a divider of the given kind and role.
continuationOf ∷ (Role → Divider) → Role → Slot → Continuation
continuationOf kind role slot = { divider: kind role, slot }

-- | One to three words and zero to three slants, each of any role.
genSlot ∷ Gen Slot
genSlot = slotOf <$> genWords <*> genBranches
  where
  slotOf words branches = { words, branches }
  genWords = do
    count ← chooseInt 1 3
    NonEmptyArray.cons' <$> genLongWord <*> vectorOf (count - 1) genLongWord
  genBranches = do
    count ← chooseInt 0 3
    vectorOf count genSlant
  genSlant = slantOf <$> genRole <*> genLongWord
  slantOf role word = Slant { role, word }
