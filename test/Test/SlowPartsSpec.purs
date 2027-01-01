-- | The slow tier in four parts (CI-1): which tests a part runs, each
-- | refusal of the list and the spec with its whole message, and the names
-- | a part writes as run. Every spec here is a small one of its own, so no
-- | slow test becomes reachable from the fast tier.
-- |
-- | `runnerSpec` is the spec scripts/slow-parts.test.mjs gives
-- | Test.PartRunner, which ends its process, to run a part with a pending
-- | test (CI-1 review, F2). No tier's spec holds it, so its pending test
-- | is never one of the fast tier's.
module Test.SlowPartsSpec (runnerSpec, slowPartsSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Data.Time.Duration (Milliseconds(..))
import Effect.Aff (error)
import Test.SlowParts
  ( keepNamed
  , namesFile
  , partFrom
  , partLabel
  , partNames
  , parts
  , pendingRefusal
  , specNames
  , specTrees
  , treeNames
  )
import Test.Spec (Spec, describe, it, pending)
import Test.Spec.Assertions (shouldEqual)
import Test.Spec.Result (Result(..))
import Test.Spec.Speed (Speed(..))
import Test.Spec.Tree (Tree(..))
import Test.Timing (Results)

slowPartsSpec ∷ Spec Unit
slowPartsSpec = describe "Test.SlowParts, the slow tier in four parts" do
  describe "which tests a part runs" do
    it "runs in each part exactly the tests the list gives it" do
      partsRunning goodList smallSpec `shouldEqual`
        [ Right [ "outer » first", "other » third" ]
        , Right [ "other » first" ]
        , Right [ "outer » inner » second" ]
        , Right [ "other » fourth" ]
        ]
    it "knows a test by its describes and itself, not its own name alone" do
      Array.index (partsRunning goodList smallSpec) 1 `shouldEqual`
        Just (Right [ "other » first" ])
    it "names the same leaf under two describes as two tests" do
      specNames smallSpec `shouldEqual`
        [ "outer » first"
        , "outer » inner » second"
        , "other » first"
        , "other » third"
        , "other » fourth"
        ]
    it "has the four parts, in order" do
      map partLabel parts `shouldEqual` [ "1", "2", "3", "4" ]
    it "reads only the four parts, exactly as written" do
      map (map partLabel <<< partFrom) partValues `shouldEqual`
        [ Just "1"
        , Just "2"
        , Just "3"
        , Just "4"
        , Nothing
        , Nothing
        , Nothing
        , Nothing
        , Nothing
        , Nothing
        , Nothing
        , Nothing
        ]
  describe "refusals, one defect at a time, in every part" do
    it "passes the list and the spec with no defect" do
      refusals goodList smallSpec `shouldEqual` everyPart []
    it "refuses a line that is not a part, a tab and a name" do
      refusals (replacedLine 2 "1other » third") smallSpec `shouldEqual`
        everyPart
          [ "line 3 of the list is not a part, a tab and a name: "
              <> "\"1other » third\""
          ]
    it "refuses a blank line" do
      refusals (goodList <> "\n") smallSpec `shouldEqual` everyPart
        [ "line 6 of the list is not a part, a tab and a name: \"\"" ]
    it "refuses a list that does not end in a newline" do
      refusals (joinWith "\n" goodLines) smallSpec `shouldEqual` everyPart
        [ "the list does not end in a newline" ]
    it "refuses a part outside 1 to 4" do
      refusals (replacedLine 2 "5\tother » third") smallSpec `shouldEqual`
        everyPart [ "line 3 of the list gives part \"5\", not 1 to 4" ]
    it "refuses a name listed twice" do
      refusals (goodList <> "3\tother » first\n") smallSpec `shouldEqual`
        everyPart [ "the list gives other » first more than once" ]
    it "refuses a part the list gives no test" do
      refusals (withoutLine 1) smallSpec `shouldEqual` everyPart
        [ "the list gives part 4 no test" ]
    it "refuses a spec with the same full name twice" do
      refusals goodList (smallSpec *> describe "other" (passing "third"))
        `shouldEqual` everyPart
          [ "the spec has more than one test named other » third" ]
    it "refuses a test in the spec that the list does not hold" do
      refusals goodList (smallSpec *> describe "other" (passing "fifth"))
        `shouldEqual` everyPart
          [ "the spec has other » fifth, which the list does not hold" ]
    it "refuses a listed name that is not in the spec" do
      refusals goodList smallerSpec `shouldEqual` everyPart
        [ "the list gives outer » first, which is not in the spec" ]
  describe "what a part writes as run" do
    it "writes only the tests that ran and passed, one a line" do
      namesFile results `shouldEqual` "quick » adds\nslow » inner » waits\n"
    it "writes nothing when no test passed" do
      namesFile [ Node (Left "none") [ Leaf "waits" Nothing ] ]
        `shouldEqual` ""
    it "refuses a pending test, by name" do
      pendingRefusal results `shouldEqual` Just
        ( "These tests are pending, and a part runs no pending test:\n"
            <> "  slow » inner » later\n"
        )
    it "refuses no run without a pending test" do
      pendingRefusal (Array.take 1 results) `shouldEqual` Nothing

-- | What each of the four parts runs, or its refusals: the names the
-- | choice gives, kept in the spec's trees as Test.Main keeps them.
partsRunning
  ∷ String → Spec Unit → Array (Either (Array String) (Array String))
partsRunning list spec = map running parts
  where
  running part = map kept (partNames list part spec)
  kept names = treeNames (keepNamed names (specTrees spec))

-- | The refusals each of the four parts gives.
refusals ∷ String → Spec Unit → Array (Array String)
refusals list spec = map (either identity (const []))
  (partsRunning list spec)

everyPart ∷ Array String → Array (Array String)
everyPart = Array.replicate 4

-- | Every value a part may be given, good ones first.
partValues ∷ Array String
partValues =
  [ "1", "2", "3", "4", "", "0", "5", "1x", " 1", "01", "+1", "1.0" ]

-- | Five tests, two of them with the leaf name "first".
smallSpec ∷ Spec Unit
smallSpec = do
  describe "outer" do
    passing "first"
    describe "inner" (passing "second")
  describe "other" do
    passing "first"
    passing "third"
    passing "fourth"

-- | The small spec without "outer » first".
smallerSpec ∷ Spec Unit
smallerSpec = do
  describe "outer" (describe "inner" (passing "second"))
  describe "other" do
    passing "first"
    passing "third"
    passing "fourth"

-- | In part 1 of its list, a test that passes and one that is pending; in
-- | each other part, one test that passes.
runnerSpec ∷ Spec Unit
runnerSpec = describe "run" do
  passing "passes"
  pending "waits"
  passing "second"
  passing "third"
  passing "fourth"

passing ∷ String → Spec Unit
passing name = it name (pure unit)

-- | The small spec's tests, sorted by name, each given a part.
goodLines ∷ Array String
goodLines =
  [ "2\tother » first"
  , "4\tother » fourth"
  , "1\tother » third"
  , "1\touter » first"
  , "3\touter » inner » second"
  ]

goodList ∷ String
goodList = joinedLines goodLines

joinedLines ∷ Array String → String
joinedLines = Array.foldMap (_ <> "\n")

-- | The good list with its line at the index replaced.
replacedLine ∷ Int → String → String
replacedLine index line = joinedLines (Array.mapWithIndex replacing goodLines)
  where
  replacing at original = if at == index then line else original

-- | The good list without its line at the index.
withoutLine ∷ Int → String
withoutLine index =
  joinedLines (Array.take index goodLines <> Array.drop (index + 1) goodLines)

-- | A run's results: a test passed at the top, one passed and one pending
-- | in a nested describe, and one failed.
results ∷ Results
results =
  [ Node (Left "quick") [ passed "adds" ]
  , Node (Left "slow")
      [ Node (Left "inner") [ passed "waits", Leaf "later" Nothing ]
      , Leaf "breaks" (Just (Failure (error "planted")))
      ]
  ]
  where
  passed name = Leaf name (Just (Success Fast (Milliseconds 1.0)))
