-- | How a phrase finds its junction and measures its object at a
-- | precision, once its least step is settled
-- | (`Features.Layout.PhraseSearch`), reusing the objects it has measured
-- | (`Features.Layout.ObjectCache`, owner ruling R2).
-- |
-- | Roughly, the object is measured at the step the search tries first
-- | and moved to each other. Exactly, at the step given for the phrase,
-- | or else at the one the rough search finds, it is measured once more
-- | in place, the phrases in it at the steps given for them or found by
-- | that rough search. A phrase among coordinated modifiers is given no
-- | steps (`Features.Layout.Branch`, `conjunctPrepared`): lowered or not,
-- | it runs the rough search where it hangs and is measured in place at
-- | the step found, so that what is nested in it is measured at the
-- | height it is drawn at (P2-T04b review round 3, F2).
module Features.Layout.PhraseFound
  ( Search
  , placed
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Domain.Geometry (Units)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Junction
  ( JunctionInput
  , Measured
  , firstTried
  , junctionParts
  , junctionPartsAt
  )
import Features.Layout.ObjectCache (Kept, Objects, Shifted)
import Features.Layout.PhraseObject (MeasuredObject)
import Features.Layout.PhraseParts (Parts)
import Features.Layout.Precision (Precision(..))
import Features.Layout.Style (Style)

-- | What the junction's search works with: its input, the object
-- | measured at a precision with the junction at a step, given the
-- | objects measured so far, the same as measured where it was and how
-- | far it moves there, and the phrase measured at each step with an
-- | object so measured.
type Search =
  { input ∷ JunctionInput
  , objectAt ∷
      Precision → Units → Objects → Either LayoutFailure (Kept MeasuredObject)
  , shiftedAt ∷
      Precision → Units → Objects → Either LayoutFailure (Kept Shifted)
  , measuredWith ∷ MeasuredObject → Measured LayoutFailure Parts
  }

-- | The step given for a phrase, and those for the phrases in its object.
type Split = { head ∷ Units, tail ∷ Array Units }

-- | The steps for the phrases in the object: given, or taken at each step
-- | the object is measured at from the rough object measured there.
data Inner = Given (Array Units) | FromRough

-- | The parts at the precision given: found by the rough search, or
-- | measured in place at the step given for the phrase, its object
-- | measured at the steps given for the phrases in it, or else at the
-- | steps the rough search finds.
placed
  ∷ Style
  → Precision
  → Search
  → Objects
  → Either LayoutFailure (Kept Parts)
placed style precision search = case precision of
  Rough → roughlyFound style search
  Exact steps → exactWith style search steps

-- | The parts measured in place at the steps given, or at those the
-- | rough search finds when none is given; a case, not `maybe`, so that
-- | the search runs only when it is needed.
exactWith
  ∷ Style
  → Search
  → Array Units
  → Objects
  → Either LayoutFailure (Kept Parts)
exactWith style search steps = case Array.uncons steps of
  Nothing → foundThenExact style search
  Just split → exactAtHead style search split

-- | The parts the search finds with the object measured roughly at the
-- | step it tries first and moved to each other.
roughlyFound ∷ Style → Search → Objects → Either LayoutFailure (Kept Parts)
roughlyFound style search objects = do
  rough ← search.objectAt Rough (firstTried style search.input) objects
  parts ← junctionParts style search.input (search.measuredWith rough.value)
  pure { value: parts, objects: rough.objects }

-- | The parts measured in place at the step the rough search finds, the
-- | phrases in the object at the steps the rough object measured at that
-- | step records for them. Taking them from the object measured at the
-- | step itself, not from the one moved there from the step the search
-- | tried first, makes them a function of the step's residue, as the
-- | rough object kept is (`Features.Layout.ObjectCache`), so the exact
-- | measurings kept, one for each residue and set of steps, are at most
-- | the period (continuation round 3, F2).
foundThenExact ∷ Style → Search → Objects → Either LayoutFailure (Kept Parts)
foundThenExact style search objects =
  roughlyFound style search objects >>= exactly
  where
  exactly found = exactFrom style search found.value.steps FromRough
    found.objects

-- | The parts measured in place at the first step given, the phrases in
-- | the object at the rest.
exactAtHead
  ∷ Style → Search → Split → Objects → Either LayoutFailure (Kept Parts)
exactAtHead style search steps =
  exactFrom style search steps.head (Given steps.tail)

-- | The parts with the object measured in place at the step given, the
-- | phrases in it at the steps given or found there, if every margin
-- | holds there as drawn, otherwise at the first step after it at which
-- | they do, the object measured again in place there (`remeasured`).
exactFrom
  ∷ Style
  → Search
  → Units
  → Inner
  → Objects
  → Either LayoutFailure (Kept Parts)
exactFrom style search steps inner objects = do
  hints ← innerSteps search steps inner objects
  object ← search.objectAt (Exact hints.value) steps hints.objects
  parts ← junctionPartsAt style search.input
    (search.measuredWith object.value)
    steps
  remeasured style search { steps, inner }
    { value: parts, objects: object.objects }

-- | The steps for the phrases in the object at the step: those given, or
-- | those the rough object measured at the step records.
innerSteps
  ∷ Search
  → Units
  → Inner
  → Objects
  → Either LayoutFailure (Kept (Array Units))
innerSteps search steps inner objects = case inner of
  Given given → givenSteps given objects
  FromRough → roughJunctions search steps objects

-- | The steps given, with the objects kept so far.
givenSteps
  ∷ Array Units → Objects → Either LayoutFailure (Kept (Array Units))
givenSteps given objects = Right { value: given, objects }

-- | The steps the rough object measured at the step records for the
-- | phrases in it.
roughJunctions
  ∷ Search → Units → Objects → Either LayoutFailure (Kept (Array Units))
roughJunctions search steps objects =
  junctionsOf <$> search.shiftedAt Rough steps objects

junctionsOf ∷ Kept Shifted → Kept (Array Units)
junctionsOf kept =
  { value: kept.value.object.parts.fragment.junctions
  , objects: kept.objects
  }

-- | The parts found from an object measured in place at the step given:
-- | as found if their junction is at that step, and otherwise found again
-- | from the object measured in place at the step they moved to, so that
-- | the object is drawn as measured where it is drawn, nested
-- | coordinations and forks included (P2-T04b review round 5, F1). The
-- | junction only moves down, never past the step at which every margin
-- | holds whatever is drawn (`Features.Layout.Junction`), so the
-- | measurings are at most that many.
remeasured
  ∷ Style
  → Search
  → { steps ∷ Units, inner ∷ Inner }
  → Kept Parts
  → Either LayoutFailure (Kept Parts)
remeasured style search measured kept
  | kept.value.steps > measured.steps =
      exactFrom style search kept.value.steps measured.inner kept.objects
  | otherwise = Right kept
