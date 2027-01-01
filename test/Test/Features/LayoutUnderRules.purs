-- | G4d's exclusions, each beside its control, the same line without the
-- | excluded feature, which does move; the threshold for crossing; the
-- | blocked steps' interval ends, through the scan that passes them; and
-- | how much one line and a line nested in clauses measure.
module Test.Features.LayoutUnderRules (layoutUnderRulesSpec) where

import Prelude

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
import Domain.Geometry (Units, fromInt)
import Effect.Class (liftEffect)
import Features.Layout.Branch (lineMeasure)
import Features.Layout.LineMeasure (Way(..))
import Features.Layout.UnderLine (chosenBy, refusedByBound)
import Partial.Unsafe (unsafeCrashWith)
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
import Test.UnderMeasures (countedHangs, plainly, unblocked)
import Test.UnderScans
  ( blockedBothWays
  , scannedIn
  , scannedSettling
  , scannedTo
  , settlesPastThree
  )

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
  -- 350 against 200 is exactly 7/4: the line's skip refuses the crossing
  -- line and its final choice keeps the line; one unit more, neither
  -- does. 3/2 in either would cross at 350. Plainly nothing is skipped.
  it "does not cross at seven fourths, and crosses one unit past"
    $ deferred \_ →
        map throughBoth [ fromInt 350, fromInt 351 ]
          `shouldEqual`
            [ { skipped: true, plainly: false, taken: fromInt 350 }
            , { skipped: false, plainly: false, taken: fromInt 200 }
            ]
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
  -- Steps 2 to 10, the own step to the bound, are all blocked and none
  -- has no gap: the phrase takes the bound, blocked as it is (R26).
  it "takes the bound, blocked, where no step serves" $ deferred \_ →
    scannedIn allBlocked identity [] `shouldEqual` Just (fromInt 10)
  -- One step below its own, step 3, the shape still shares band 0 with
  -- one beside it, which it does not meet; step 4 is in band 1 (R32).
  it "passes over by the bands a step the exact shapes leave, not the next"
    $ deferred \_ →
        blockedBothWays [ 3, 4 ]
          `shouldEqual` { exact: [ false, false ], bands: [ true, false ] }
  -- Before G4d's shortcuts, 66, 77 and 101. Two fewer than by 3:2 here:
  -- the line kept is 6401 wide and the crossing line's bound 4160, which
  -- passes 3:2 and fails 7:4, so the crossing is skipped (G4e); nested,
  -- the bound skips a clause line's crossing by either.
  it "counts the words measured for one line" do
    counted ← liftEffect
      (countedDrawing (subjectLine (Plain (slotWith "s" pair)) predicate))
    counted `shouldEqual` { outcome: "drawn", calls: 54 }
  -- A slot holding a clause is never measured again, so the clauses
  -- around the line that moves add only their own words.
  it "counts the words measured for a line nested three clauses deep" do
    counted ← liftEffect (countedDrawing nested)
    counted `shouldEqual` { outcome: "drawn", calls: 65 }
  -- Each slot holding a clause holds the pair too, which never moves.
  it "counts the words measured where each clause's slot holds phrases"
    do
      counted ← liftEffect (countedDrawing nestedWithPairs)
      counted `shouldEqual` { outcome: "drawn", calls: 89 }
  -- Without the blocked steps, the scan hangs "in" at each of them that
  -- what it surely draws there does not rule out; plainly, at each.
  -- With them, plainly hangs it 5 times: 8 before the steps passed over
  -- by the bands (ruling R32). By the shortcuts once fewer, the line's
  -- crossing skipped by its bound at 7:4, as in the count above (G4e).
  it "counts the hangs of the phrases on one line" do
    hangs ← liftEffect (countedHangs lineMeasure control)
    withoutBlocked ← liftEffect (countedHangs (unblocked lineMeasure) control)
    plain ← liftEffect (countedHangs (plainly lineMeasure) control)
    plainUnblocked ← liftEffect
      (countedHangs (unblocked (plainly lineMeasure)) control)
    { hangs, withoutBlocked, plain, plainUnblocked } `shouldEqual`
      { hangs: { outcome: "planned", calls: 4 }
      , withoutBlocked: { outcome: "planned", calls: 11 }
      , plain: { outcome: "planned", calls: 5 }
      , plainUnblocked: { outcome: "planned", calls: 47 }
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
  allBlocked = { after: fromInt (-1), before: fromInt 9 }

-- | Against a crossing line, or its bound, 200 wide, the line kept at the
-- | width given: whether the line's skip refuses it by the shortcuts and
-- | plainly, and the width of the line its final choice draws. Plainly
-- | the bound must never be asked for: asking crashes the test.
throughBoth
  ∷ Units → { skipped ∷ Boolean, plainly ∷ Boolean, taken ∷ Units }
throughBoth kept =
  { skipped: refusedByBound Shortcuts kept (\_ → Just crossing)
  , plainly: refusedByBound Plainly kept neverAsked
  , taken: chosenBy identity kept crossing
  }
  where
  crossing = fromInt 200
  neverAsked _ = unsafeCrashWith "the bound was asked for plainly"

-- | Whether the line's phrases stand otherwise than on today's line.
moves ∷ Diagram → Either String Boolean
moves diagram = (/=) <$> planned diagram <*> plannedToday diagram
