-- | The timing report (P2-T04e ruling 3) and the list of test names a run
-- | writes, over results built by hand, and the clock that measures a
-- | test, a failing one too.
module Test.TimingSpec (timingSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), isLeft)
import Data.Maybe (Maybe(..))
import Data.Time.Duration (Milliseconds(..))
import Effect.Aff (Aff, delay, error, throwError, try)
import Effect.Class (liftEffect)
import Effect.Ref as Ref
import Test.Spec (ComputationType(..), Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.Spec.Result (Result(..))
import Test.Spec.Speed (Speed(..))
import Test.Spec.Tree (Tree(..))
import Test.Timing
  ( Measured
  , Results
  , describeTimings
  , measuredBy
  , testNames
  , timingReport
  )

timingSpec ∷ Spec Unit
timingSpec = describe "Test.Timing, the timing report" do
  it "times each top-level describe by its tests' times, slowest first" do
    describeTimings results measured `shouldEqual`
      [ { name: "failing", milliseconds: 40.6 }
      , { name: "slow", milliseconds: 30.4 }
      , { name: "quick", milliseconds: 5.0 }
      , { name: "empty", milliseconds: 0.0 }
      ]
  it "prints a line a describe, slowest first, then the total" do
    timingReport "fast" (describeTimings results measured) `shouldEqual`
      ( "Time per top-level describe, slowest first (fast tier):\n"
          <> "     41 ms  failing\n"
          <> "     30 ms  slow\n"
          <> "      5 ms  quick\n"
          <> "      0 ms  empty\n"
          <> "     76 ms  in all\n"
      )
  it "gives describes that share a name one line, counted once" do
    describeTimings repeated measured `shouldEqual`
      [ { name: "slow", milliseconds: 30.4 }
      , { name: "quick", milliseconds: 5.0 }
      ]
  it "measures how long a failing test ran, and still fails it" do
    record ← liftEffect (Ref.new [])
    outcome ← try (measuredBy record failingTest plantedFailure)
    found ← liftEffect (Ref.read record)
    isLeft outcome `shouldEqual` true
    map measuredFor found `shouldEqual`
      [ { path: [ "outer", "fails" ], atLeast: true } ]
  it "names each test by its describes and itself" do
    testNames results `shouldEqual`
      [ "quick » adds"
      , "slow » inner » waits"
      , "slow » checks"
      , "failing » breaks"
      ]

-- | Four describes: one nested, one with no test, and one whose test
-- | fails late, which the runner gives no duration.
results ∷ Results
results =
  [ Node (Left "quick") [ passed "adds" Fast 5.0 ]
  , Node (Left "slow")
      [ Node (Left "inner") [ passed "waits" Slow 20.0 ]
      , passed "checks" Medium 10.4
      ]
  , Node (Left "empty") []
  , Node (Left "failing")
      [ Leaf "breaks" (Just (Failure (error "planted"))) ]
  ]
  where
  passed name speed milliseconds =
    Leaf name (Just (Success speed (Milliseconds milliseconds)))

-- | Two describes named "slow", one holding the nested test and one the
-- | other, around one named "quick": as the slow tier builds its groups.
repeated ∷ Results
repeated =
  [ Node (Left "slow")
      [ Node (Left "inner") [ passed "waits" Slow 20.0 ] ]
  , Node (Left "quick") [ passed "adds" Fast 5.0 ]
  , Node (Left "slow") [ passed "checks" Medium 10.4 ]
  ]
  where
  passed name speed milliseconds =
    Leaf name (Just (Success speed (Milliseconds milliseconds)))

-- | Each test's measured time, the failing one's too.
measured ∷ Array Measured
measured =
  [ { path: [ "quick", "adds" ], milliseconds: 5.0 }
  , { path: [ "slow", "inner", "waits" ], milliseconds: 20.0 }
  , { path: [ "slow", "checks" ], milliseconds: 10.4 }
  , { path: [ "failing", "breaks" ], milliseconds: 40.6 }
  ]

-- | How long the planted failure runs before it fails.
failureDelay ∷ Number
failureDelay = 40.0

-- | The least time the clock may show for it: timers in Node may fire up
-- | to a millisecond early, and the margin covers that.
leastShown ∷ Number
leastShown = 30.0

failingTest ∷ ComputationType
failingTest = TestWithName (NonEmptyArray.cons' "outer" [ "fails" ])

plantedFailure ∷ Aff Unit
plantedFailure = do
  delay (Milliseconds failureDelay)
  throwError (error "planted")

measuredFor ∷ Measured → { path ∷ Array String, atLeast ∷ Boolean }
measuredFor test =
  { path: test.path, atLeast: test.milliseconds >= leastShown }
