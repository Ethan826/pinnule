-- | G4d keeps the phrases on a phrase's object side by side, whether
-- | the object is plain or compound, at any depth (coordinator's ruling
-- | R22, review 1's F1), while the same phrases on a compound
-- | predicate's conjunct still pass under; and the work of compound
-- | objects nested in one another, counted in words measured, grows by
-- | a fixed amount with each level, not by doubling.
module Test.Features.LayoutUnderObjects (layoutUnderObjectsSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Domain.Diagram
  ( Branch
  , Diagram
  , Fork
  , Part(..)
  , Role(..)
  , Sides(..)
  )
import Domain.Geometry (fromInt)
import Effect.Class (liftEffect)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.UnderChecks (stepsOfIn)
import Test.UnderFixtures
  ( countedDrawing
  , drawnUnder
  , phrase
  , phraseOnPart
  , planned
  , plannedToday
  , slotWith
  , subjectLine
  )

layoutUnderObjectsSpec ∷ Spec Unit
layoutUnderObjectsSpec = describe "G4d phrases on a compound object" do
  -- "in" stays at its own step, beside "on", as on a plain object.
  it "keeps the phrases on a compound object's conjunct side by side"
    $ deferred \_ →
        map stepsOfIn (drawnUnder onCompoundObject)
          `shouldEqual` Right (Just (fromInt 83))
  -- The control: the same pair on a compound predicate's conjunct, where
  -- "in" passes under "on", and so stands otherwise than on the line
  -- with no phrase moved on any line.
  it "passes a phrase under on a compound predicate's conjunct"
    $ deferred \_ →
        { drawn: map stepsOfIn (drawnUnder onCompoundPredicate)
        , moves: (/=) <$> planned onCompoundPredicate
            <*> plannedToday onCompoundPredicate
        }
          `shouldEqual`
            { drawn: Right (Just (fromInt 127)), moves: Right true }
  -- The fourth level adds sixteen words measured to the third's 59;
  -- passing phrases under on the objects' lines measured 2819 and 14119.
  it "counts the words measured for compound objects three and four deep"
    do
      three ← liftEffect (countedDrawing (nestedObjects 3))
      four ← liftEffect (countedDrawing (nestedObjects 4))
      { three, four } `shouldEqual`
        { three: { outcome: "drawn", calls: 59 }
        , four: { outcome: "drawn", calls: 75 }
        }
  where
  predicate = [ Plain (slotWith "v" []) ]
  onCompoundObject = subjectLine
    (Plain (slotWith "s" [ phraseOnPart "of" (compoundOf pair) ]))
    predicate
  onCompoundPredicate = subjectLine (Plain (slotWith "s" []))
    [ Forked (forkOf Opening Primary pair) ]

-- | The two phrases whose first may pass under the second.
pair ∷ Array Branch
pair = [ phrase "in" "atmosphere", phrase "on" "y" ]

-- | A compound object whose first conjunct holds the branches given.
compoundOf ∷ Array Branch → Part
compoundOf branches = Forked (forkOf Opening Secondary branches)

-- | A fork of two conjuncts, the first holding the branches given.
forkOf ∷ Sides → Role → Array Branch → Fork
forkOf sides role branches =
  { role
  , joinerRole: Connector
  , sides
  , first: { first: slotWith "x" branches, rest: [] }
  , rest: NonEmptyArray.singleton
      { joiner: "and", conjunct: { first: slotWith "z" [], rest: [] } }
  , correlative: Nothing
  , shared: []
  }

-- | A subject's phrase whose compound object's first conjunct holds a
-- | phrase on the next compound object, and "on y", the depth given.
nestedObjects ∷ Int → Diagram
nestedObjects depth = subjectLine
  (Plain (slotWith "s" [ phraseOnPart "of" (objectAt depth) ]))
  [ Plain (slotWith "v" []) ]
  where
  objectAt level
    | level <= 1 = compoundOf pair
    | otherwise = enclosing level
  enclosing level = compoundOf (holding (objectAt (level - 1)))
  holding inner = [ phraseOnPart "in" inner, phrase "on" "y" ]
