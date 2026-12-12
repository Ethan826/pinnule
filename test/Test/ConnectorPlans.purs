-- | The plans the generated property of placing pending clauses builds
-- | its levels from (P3-T02a ruling 7; `Test.ConnectorLevels`): two to
-- | four real slots, with slants that lean under later words and phrases
-- | whose objects stand deeper, each slot given, three times in four, a
-- | synthetic clause under its word or its phrase's object; half of them
-- | arranged as the design's `depths.py` arranges anchors, a wide clause
-- | before a deeper anchor to its right (review 1, F4).
module Test.ConnectorPlans
  ( genPlans
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Data.String.CodeUnits (fromCharArray)
import Data.Tuple (Tuple(..))
import Domain.Diagram (Branch(..), Part(..), Port(..), Role(..), Slot)
import Test.ConnectorClauses (ClauseShape)
import Test.ConnectorLevels (Planned, SlotPlan)
import Test.QuickCheck.Gen (Gen, chooseInt, elements, frequency, vectorOf)

-- | Half the levels mixed, half arranged as the design's `depths.py`.
genPlans ∷ Gen (Array SlotPlan)
genPlans = frequency
  (NonEmptyArray.cons' (Tuple 1.0 genMixed) [ Tuple 1.0 genDepths ])

-- | Two to four slots, each planned with a clause or not.
genMixed ∷ Gen (Array SlotPlan)
genMixed = do
  count ← chooseInt 2 4
  vectorOf count genPlan

-- | The design's `depths.py` arrangement (review 1, F4): one or two
-- | slots with a wide clause under any of their words, then a slot whose
-- | clause hangs under its phrase's object, deeper and to the right,
-- | then perhaps one more. The wide clause's shelf, compared in u,
-- | is what keeps it out of the deeper anchor's column: in real x it
-- | would reach no further than that anchor's x, which lies 3/4 of its
-- | depth right of its u.
genDepths ∷ Gen (Array SlotPlan)
genDepths = do
  before ← chooseInt 1 2 >>= flip vectorOf genWide
  deeper ← genDeeper
  after ← chooseInt 0 1 >>= flip vectorOf genPlan
  pure (before <> [ deeper ] <> after)

-- | A slot with a clause whose predicate's line runs far on.
genWide ∷ Gen SlotPlan
genWide = do
  slot ← genSlot
  under ← elements (wordsOf slot)
  shape ← genShape
  right ← chooseInt 4000 12000
  pure { slot, clause: Just { under, shape: shape { right = right } } }

-- | A slot with a phrase, its clause under the phrase's object.
genDeeper ∷ Gen SlotPlan
genDeeper = do
  text ← genWord
  phrase ← genPhrase
  shape ← genShape
  let
    slot =
      { words: NonEmptyArray.singleton text
      , branches: [ phrase ]
      , appositive: Nothing
      , clauses: []
      , port: NoPort
      }
    under = NonEmptyArray.last (wordsOf slot)
  pure { slot, clause: Just { under, shape } }

genPlan ∷ Gen SlotPlan
genPlan = do
  slot ← genSlot
  clause ← frequency
    ( NonEmptyArray.cons' (Tuple 1.0 (pure Nothing))
        [ Tuple 3.0 (Just <$> genPlanned slot) ]
    )
  pure { slot, clause }

-- | A clause under the slot's word, or under its phrase's object's.
genPlanned ∷ Slot → Gen Planned
genPlanned slot = { under: _, shape: _ } <$> elements (wordsOf slot)
  <*> genShape

genShape ∷ Gen ClauseShape
genShape = { word: _, width: _, right: _, depth: _ } <$> genWord
  <*> chooseInt 800 8000
  <*> chooseInt 0 12000
  <*> chooseInt 800 3200

-- | One word, and no branch, a slant or two, or a phrase.
genSlot ∷ Gen Slot
genSlot = slotOf <$> genWord <*> genBranches
  where
  slotOf text branches =
    { words: NonEmptyArray.singleton text
    , branches
    , appositive: Nothing
    , clauses: []
    , port: NoPort
    }

genBranches ∷ Gen (Array Branch)
genBranches = do
  kind ← chooseInt 0 3
  case kind of
    0 → pure []
    1 → Array.singleton <$> genSlant
    2 → vectorOf 2 genSlant
    _ → Array.singleton <$> genPhrase

genSlant ∷ Gen Branch
genSlant = slantOf <$> genWord
  where
  slantOf text = Slant { role: Secondary, word: text, dependents: [] }

genPhrase ∷ Gen Branch
genPhrase = phraseOf <$> genWord <*> genWord
  where
  phraseOf preposition object = Phrase
    { role: Secondary
    , preposition
    , dependents: []
    , object: Plain
        { words: NonEmptyArray.singleton object
        , branches: []
        , appositive: Nothing
        , clauses: []
        , port: NoPort
        }
    , phraseDependents: []
    }

-- | A word of one to six letters.
genWord ∷ Gen String
genWord = do
  length ← chooseInt 1 6
  fromCharArray <$> vectorOf length
    (elements (NonEmptyArray.cons' 'a' [ 'M', 'x', 'g', 'W' ]))

-- | The slot's own word and its phrases' objects' words.
wordsOf ∷ Slot → NonEmptyArray.NonEmptyArray String
wordsOf slot = NonEmptyArray.cons' (NonEmptyArray.head slot.words)
  (Array.concatMap objectWords slot.branches)
  where
  objectWords branch = case branch of
    Phrase phrase → partWords phrase.object
    _ → []
  partWords part = case part of
    Plain object → NonEmptyArray.toArray object.words
    Forked _ → []
