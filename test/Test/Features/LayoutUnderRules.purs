-- | G4d's exclusions, each beside its control, the same line without the
-- | excluded feature, which does move; the threshold for crossing; the
-- | blocked steps' interval ends, through the scan that passes them; and
-- | how much one line and a line nested in clauses measure.
module Test.Features.LayoutUnderRules (layoutUnderRulesSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Monoid (power)
import Domain.Diagram
  ( Apposition(..)
  , Branch(..)
  , Diagram
  , Part(..)
  , Port(..)
  , Role(..)
  , Sides(..)
  )
import Domain.Extent (noExtent)
import Domain.Fragment (Fragment, unconnected)
import Domain.Geometry (Point(..), Units, boxOf, fromInt)
import Effect.Class (liftEffect)
import Features.Layout.Branch (lineMeasure)
import Features.Layout.CoordinationDepth (clearestPhrase)
import Features.Layout.Descenders (Forbidden)
import Features.Layout.Lowering (Lowering(..))
import Features.Layout.UnderBlocked (isBlocked)
import Features.Layout.UnderLine (crossesAt)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.UnderFixtures
  ( countedDrawing
  , phrase
  , phraseOn
  , planned
  , plannedToday
  , relativeOf
  , slant
  , slotWith
  , subjectLine
  )
import Test.UnderMeasures (countedHangs, unblocked)

layoutUnderRulesSpec ∷ Spec Unit
layoutUnderRulesSpec = describe "G4d which phrases pass under" do
  it "moves the control line" $ deferred \_ →
    moves (subjectLine (Plain (slotWith "s" pair)) predicate)
      `shouldEqual` Right true
  it "keeps a slot with an appositive of its own" $ deferred \_ →
    moves (subjectLine (Plain withAppositive) predicate) `shouldEqual` Right
      false
  -- The phrases' objects are long enough that passing one under the
  -- other would shorten the line with the clause too, as the control's.
  it "keeps a slot holding a clause" $ deferred \_ →
    { held: moves (subjectLine (Plain withClause) predicate)
    , control: moves (subjectLine (Plain (slotWith "s" longPair)) predicate)
    }
      `shouldEqual` { held: Right false, control: Right true }
  it "keeps joined modifiers, and moves the phrase after them alone"
    $ deferred \_ →
        moves
          (subjectLine (Plain (slotWith "s" [ joined, slant "y" ])) predicate)
          `shouldEqual` Right false
  it "keeps a fork's shared modifiers" $ deferred \_ →
    moves (subjectLine (Forked sharedFork) predicate) `shouldEqual` Right false
  it "keeps the phrases on an object's own line" $ deferred \_ →
    moves
      ( subjectLine
          (Plain (slotWith "s" [ phraseOn "of" (slotWith "x" pair) ]))
          predicate
      )
      `shouldEqual` Right false
  it "keeps a phrase holding its clause's port" $ deferred \_ →
    moves
      ( subjectLine
          ( Plain
              (slotWith "s" [ phraseOn "in" holdingPort, phrase "on" "y" ])
          )
          predicate
      )
      `shouldEqual` Right false
  it "moves a phrase whose object has an appositive" $ deferred \_ →
    moves
      ( subjectLine
          (Plain (slotWith "s" [ phraseOn "in" daisy, phrase "on" "y" ]))
          predicate
      )
      `shouldEqual` Right true
  it "does not cross at one and a half times, and crosses one unit past"
    $ deferred \_ →
        [ crossesAt (fromInt 300) (fromInt 200)
        , crossesAt (fromInt 301) (fromInt 200)
        ]
          `shouldEqual` [ false, true ]
  -- The phrase's own step is 2; steps 4 and 5 lie inside the open
  -- interval from 1 to 4 steps below it.
  it "tries a step at either end of a blocked interval, and none inside"
    $ deferred \_ →
        map scannedTo [ [ 3, 5, 6 ], [ 6 ], [ 4, 7 ] ]
          `shouldEqual` [ Just (fromInt 3), Just (fromInt 6), Just (fromInt 7) ]
  -- Asked for step 3, which is free, the phrase settles at step 4,
  -- inside the interval, where it would clear; step 6 clears after it.
  it "passes over a phrase that settles in a blocked step it was not asked"
    $ deferred \_ →
        scannedSettling settlesPastThree [ 4, 6 ]
          `shouldEqual` Just (fromInt 6)
  -- Steps 2 and 3, the phrase's own and the next, are blocked; step 4
  -- is the first no wider than the bound's, where none is the least.
  it "takes a blocked own step neither as clear nor as the earliest"
    $ deferred \_ →
        map (scannedIn ownBlocked identity) [ [ 2 ], [] ]
          `shouldEqual` [ Just (fromInt 4), Just (fromInt 4) ]
  it "counts the words measured for one line" do
    counted ← liftEffect
      (countedDrawing (subjectLine (Plain (slotWith "s" pair)) predicate))
    counted `shouldEqual` { outcome: "drawn", calls: 66 }
  -- A slot holding a clause is never measured again, so the clauses
  -- around the line that moves add only their own words.
  it "counts the words measured for a line nested three clauses deep" do
    counted ← liftEffect (countedDrawing nested)
    counted `shouldEqual` { outcome: "drawn", calls: 77 }
  -- Each slot holding a clause holds the pair too, which never moves.
  it "counts the words measured where each clause's slot holds phrases"
    do
      counted ← liftEffect (countedDrawing nestedWithPairs)
      counted `shouldEqual` { outcome: "drawn", calls: 101 }
  -- Without the blocked steps, the scan hangs "in" at each of them.
  it "counts the hangs of the phrases on one line" do
    hangs ← liftEffect (countedHangs lineMeasure control)
    withoutBlocked ← liftEffect (countedHangs (unblocked lineMeasure) control)
    { hangs, withoutBlocked } `shouldEqual`
      { hangs: { outcome: "planned", calls: 8 }
      , withoutBlocked: { outcome: "planned", calls: 47 }
      }
  where
  control = subjectLine (Plain (slotWith "s" pair)) predicate
  nestedWithPairs = subjectLine
    (Plain (holdingPair (holdingPair (holdingPair (slotWith "w" pair)))))
    predicate
  holdingPair inner = (slotWith "s" pair) { clauses = [ relativeOf inner ] }
  pair = [ phrase "in" "atmosphere", phrase "on" "y" ]
  predicate = [ Plain (slotWith "v" []) ]
  withAppositive = (slotWith "s" pair)
    { appositive = Just
        (SimpleApposition { words: NonEmptyArray.singleton "t", branches: [] })
    }
  longPair = [ phrase "in" (power "x" 24), phrase "on" (power "y" 24) ]
  withClause = (slotWith "s" longPair)
    { clauses = [ relativeOf (slotWith "b" []) ] }
  joined = Coordination
    { role: Secondary
    , joinerRole: Connector
    , first: phrase "in" "atmosphere"
    , rest: NonEmptyArray.singleton { joiner: "and", branch: phrase "on" "x" }
    }
  sharedFork =
    { role: Primary
    , joinerRole: Connector
    , sides: Closing
    , first: { first: slotWith "a" [], rest: [] }
    , rest: NonEmptyArray.singleton
        { joiner: "and", conjunct: { first: slotWith "b" [], rest: [] } }
    , correlative: Nothing
    , shared: pair
    }
  holdingPort = (slotWith "atmosphere" []) { port = LineEnd }
  daisy = (slotWith "daisy" [])
    { appositive = Just
        ( SimpleApposition
            { words: NonEmptyArray.singleton "eye", branches: [] }
        )
    }
  nested = subjectLine (Plain (holding (holding (holding (slotWith "w" pair)))))
    predicate
  holding inner = (slotWith "s" []) { clauses = [ relativeOf inner ] }
  ownBlocked = { after: fromInt (-1), before: fromInt 2 }

-- | Whether the line's phrases stand otherwise than on today's line.
moves ∷ Diagram → Either String Boolean
moves diagram = (/=) <$> planned diagram <*> plannedToday diagram

-- | The step the scan of `clearestPhrase` takes for a phrase whose own
-- | step is 2, hung at the bound at step 10, whose gap is the least at
-- | the steps given alone, steps 4 and 5 blocked.
scannedTo ∷ Array Int → Maybe Units
scannedTo = scannedSettling identity

-- | A hanging asked for step 3 that settles at step 4.
settlesPastThree ∷ Units → Units
settlesPastThree step
  | step == fromInt 3 = fromInt 4
  | otherwise = step

-- | As `scannedTo`, the phrase asked for a step from it on hung at the
-- | step the function gives.
scannedSettling ∷ (Units → Units) → Array Int → Maybe Units
scannedSettling = scannedIn { after: fromInt 1, before: fromInt 4 }

-- | As `scannedSettling`, the steps inside the interval given from the
-- | phrase's own step blocked.
scannedIn ∷ Forbidden → (Units → Units) → Array Int → Maybe Units
scannedIn interval settle clear = case scanned of
  Right kept → Array.head kept.value.junctions
  Left _ → Nothing
  where
  scanned = clearestPhrase
    { gapOf, atLeast: const mempty, blocked: isBlocked blocked }
    mempty
    mempty
    { hang: hungAt, within: unknown }
  blocked = { own: fromInt 2, forbidden: [ interval ] }
  gapOf fragment
    | Array.any (atClear fragment) clear = mempty
    | otherwise = fromInt 1
  atClear fragment step = Array.head fragment.junctions == Just (fromInt step)
  hungAt lowering objects = pure { value: atStep (stepFor lowering), objects }
  unknown _ _ objects = pure { value: Nothing, objects }
  stepFor lowering = case lowering of
    Nothing → fromInt 2
    Just (FromStep steps) → settle steps
    Just (Beneath _) → fromInt 10

-- | A fragment that draws nothing, its one junction at the step.
atStep ∷ Units → Fragment
atStep step = unconnected
  { bounds: boxOf origin origin
  , anchors:
      { left: origin
      , right: origin
      , attachments: []
      , marked: { first: origin, last: origin }
      }
  , primitives: []
  , shapes: []
  , extent: noExtent
  , junctions: [ step ]
  , crossings: []
  }
  where
  origin = Point { x: fromInt 0, y: fromInt 0 }
