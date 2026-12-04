-- | The objects a coordination's depth scan reuses by band shift
-- | (`Features.Layout.ObjectCache`, owner ruling R2) are measured only
-- | when nothing is kept for their residue (P2-T04b review round 4, F1).
-- | With the fixtures' band height of 400 the period is 100 steps: steps
-- | 0 to 99 are each measured, and steps 100 to 399, whose residues are
-- | all kept, are asked with a measuring that crashes the test if it is
-- | ever run. A cache that computes the measuring before it looks, and
-- | throws the result away on a hit, runs it there and fails.
module Test.Features.LayoutObjectCache
  ( layoutObjectCacheSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either(..), either)
import Data.Foldable (foldM)
import Data.Lazy (force)
import Data.Maybe (fromMaybe)
import Domain.Fragment (Fragment)
import Domain.Geometry (Units, fromInt)
import Features.Layout.Branch (slotFragment)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.ObjectCache (Objects, keptObject, noObjects)
import Features.Layout.PhraseObject (MeasuredObject)
import Features.Layout.Precision (Precision(..))
import Features.Layout.Style (Style)
import Partial.Unsafe (unsafeCrashWith)
import Test.CoordinatedContext (wholeSteps)
import Test.Deferred (deferred)
import Test.LayoutDiagrams (slotOf)
import Test.LayoutFixtures (referenceStyle)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

-- | The steps after which an object at the fixtures' settings repeats
-- | moved, 400 / gcd (400, 4).
periodSteps ∷ Int
periodSteps = 100

-- | How many periods of steps the test asks for.
periods ∷ Int
periods = 4

-- | The objects asked for so far, in order, and the cache.
type Asked = { objects ∷ Objects, values ∷ Array MeasuredObject }

-- | How an object is measured at a precision with its line at a step.
type Measure = Precision → Units → Either LayoutFailure MeasuredObject

layoutObjectCacheSpec ∷ Spec Unit
layoutObjectCacheSpec = describe "Features.Layout.ObjectCache" do
  it "measures one period of steps, and none again at later periods" do
    deferred \_ → either fail counted (force referenceStyle >>= askedOver)
  where
  counted found = found `shouldEqual`
    { measured: periodSteps
    , later: Array.range periodSteps (periods * periodSteps - 1)
    }

-- | How many of the first period's objects were measured where asked,
-- | and the step of each later one, none measured.
askedOver
  ∷ Style → Either String { measured ∷ Int, later ∷ Array Int }
askedOver style = do
  fragment ← lmap show (slotFragment style (slotOf "it" []))
  first ← askedAt style (measuredAs fragment) none
    (Array.range 0 (periodSteps - 1))
  later ← askedAt style neverMeasured first.objects
    (Array.range periodSteps (periods * periodSteps - 1))
  pure
    { measured: Array.length (Array.filter (isAsMeasured fragment) first.values)
    , later: map (stepOf <<< _.steps) later.values
    }
  where
  none = noObjects
  stepOf steps = fromMaybe (-1) (wholeSteps steps)

-- | Each step asked for in turn, the cache carried from one to the next.
askedAt ∷ Style → Measure → Objects → Array Int → Either String Asked
askedAt style measure objects =
  foldM (askedNext style measure) { objects, values: [] }

askedNext ∷ Style → Measure → Asked → Int → Either String Asked
askedNext style measure asked step = do
  kept ← lmap show
    (keptObject style measure (Exact []) (fromInt step) asked.objects)
  pure { objects: kept.objects, values: Array.snoc asked.values kept.value }

-- | A measuring that gives the fragment, unmoved, at any step.
measuredAs ∷ Fragment → Measure
measuredAs fragment _ steps =
  Right { steps, parts: { fragment, words: fragment, branches: [] } }

-- | A measuring the test must never run.
neverMeasured ∷ Measure
neverMeasured _ _ =
  unsafeCrashWith "measured again at a step whose residue was kept"

-- | Whether the object is the fragment as measured, not one moved.
isAsMeasured ∷ Fragment → MeasuredObject → Boolean
isAsMeasured fragment object =
  object.parts.fragment.primitives == fragment.primitives
