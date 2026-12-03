-- | The report each test run prints (P2-T04e ruling 3): how long each
-- | top-level describe took, the sum of its tests' running times, slowest
-- | first; and the full name of every test the run ran, so that two runs
-- | can be compared as sets. Each test's time is measured around it by
-- | `timed`, whether it passes or fails, since the runner reports no
-- | duration for a failure. No time limit fails a run: timings vary by
-- | machine, and the report is information.
module Test.Timing
  ( Measured
  , Results
  , Timing
  , describeTimings
  , measuredBy
  , timed
  , timingReport
  , testNames
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (either)
import Data.Foldable (sum)
import Data.Int (round)
import Data.String (joinWith)
import Data.String as String
import Effect (Effect)
import Effect.Aff (Aff, throwError, try)
import Effect.Class (liftEffect)
import Effect.Ref (Ref)
import Effect.Ref as Ref
import Test.Spec (ComputationType(..), Spec, hoistSpec)
import Test.Spec.Result (Result)
import Test.Spec.Tree (Tree(..))

-- | The results of a run, as the runner returns them.
type Results = Array (Tree String Void Result)

-- | How long one top-level describe took, in milliseconds.
type Timing = { name ∷ String, milliseconds ∷ Number }

-- | How long one test ran, passing or failing: its describes' names and
-- | its own, outermost first.
type Measured = { path ∷ Array String, milliseconds ∷ Number }

-- | Milliseconds on a monotonic clock.
foreign import elapsedMilliseconds ∷ Effect Number

-- | The spec with each test measured into the record as it runs.
timed ∷ Ref (Array Measured) → Spec Unit → Spec Unit
timed record = hoistSpec identity (measuredBy record)

-- | A test measured into the record, whether it passes or fails; a
-- | cleanup is left as it is.
measuredBy ∷ Ref (Array Measured) → ComputationType → Aff ~> Aff
measuredBy record (TestWithName name) =
  measuredAs record (NonEmptyArray.toArray name)
measuredBy _ (CleanUpWithContext _) = identity

measuredAs ∷ Ref (Array Measured) → Array String → Aff ~> Aff
measuredAs record path test = do
  start ← liftEffect elapsedMilliseconds
  outcome ← try test
  end ← liftEffect elapsedMilliseconds
  liftEffect (Ref.modify_ (add { path, milliseconds: end - start }) record)
  either throwError pure outcome
  where
  add measured = flip Array.snoc measured

-- | Each top-level describe's time, the sum of its tests' measured
-- | times, slowest first. Describes that share a name (the slow tier
-- | runs several groups under one) are one line, so no test is counted
-- | twice: a test is known by its path alone.
describeTimings ∷ Results → Array Measured → Array Timing
describeTimings results measured =
  Array.sortBy slowestFirst (map timingOf names)
  where
  names = Array.nub (map nameOf results)
  slowestFirst a b = compare b.milliseconds a.milliseconds
  timingOf name = { name, milliseconds: within name }
  within name = sum (map _.milliseconds (Array.filter (under name) measured))
  under name test = Array.head test.path == pure name

-- | One line a describe, slowest first, under a heading naming the tier,
-- | then the sum of them all.
timingReport ∷ String → Array Timing → String
timingReport tier timings = joinWith "\n" lines <> "\n"
  where
  lines = [ heading ] <> map lineOf timings <> [ total ]
  heading = "Time per top-level describe, slowest first (" <> tier
    <> " tier):"
  lineOf timing = aligned timing.milliseconds <> "  " <> timing.name
  total = aligned (sum (map _.milliseconds timings)) <> "  in all"

-- | Every test's name: its describes' names and its own, joined by » as
-- | the console reporter joins them.
testNames ∷ Results → Array String
testNames = Array.concatMap (namesUnder [])

nameOf ∷ Tree String Void Result → String
nameOf (Node label _) = either identity absurd label
nameOf (Leaf name _) = name

namesUnder ∷ Array String → Tree String Void Result → Array String
namesUnder path tree@(Node _ children) =
  Array.concatMap (namesUnder (path <> [ nameOf tree ])) children
namesUnder path (Leaf name _) = [ joinWith " » " (path <> [ name ]) ]

-- | Milliseconds, whole, right-aligned in a column.
aligned ∷ Number → String
aligned milliseconds = padding <> text
  where
  text = show (round milliseconds) <> " ms"
  padding = joinWith "" (Array.replicate width " ")
  width = columnWidth - String.length text

columnWidth ∷ Int
columnWidth = 10
