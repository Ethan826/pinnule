-- | How a phrase settled once (`Features.Layout.Phrase`) settles the
-- | least step of its junction, lowered as a coordination asks, if it
-- | does, before finding its junction and measuring its object
-- | (`Features.Layout.PhraseFound`), reusing the objects it has measured
-- | (`Features.Layout.ObjectCache`, owner ruling R2).
-- |
-- | A compound object measured in place (`Features.Layout.ObjectMeasure`,
-- | review round 4, F2) has no rise known beforehand: it is measured
-- | roughly in place, through the cache, at the junction's least step
-- | before any lowering, and rises as it does there (continuation round
-- | 2, F1), so that no measuring of the object falls outside the budget.
-- | Measured where it is drawn, it may rise a few units more, so its rise
-- | there is checked again (`checkedInPlace`).
module Features.Layout.PhraseSearch
  ( searchedParts
  , flooredFor
  ) where

import Prelude

import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import Domain.Geometry (Point(..), Units, fromInt, minCorner, negateUnits)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Lowering (Lowering, loweredFloor)
import Features.Layout.ObjectCache (Kept, Objects)
import Features.Layout.PhraseFound (Search, placed)
import Features.Layout.PhraseLine (stepsFrom)
import Features.Layout.PhraseObject (MeasuredObject, stepsBelowLine)
import Features.Layout.PhraseParts (Parts)
import Features.Layout.Precision (Precision(..), withoutSteps)
import Features.Layout.Style (Style)

-- | The parts at the precision, the object rising the height given, or
-- | as it rises measured in place, its least step lowered as a
-- | coordination asks, if it does; with the objects measured so far.
searchedParts
  ∷ Style
  → Precision
  → Maybe Units
  → Maybe Lowering
  → Search
  → Objects
  → Either LayoutFailure (Kept Parts)
searchedParts style precision rise below search objects = case rise of
  Just height → placedRising style precision below search height objects
  Nothing → placedInPlace style precision below search objects

-- | The search with its least step deep enough for an object rising the
-- | height given, lowered as a coordination asks, if it does.
flooredFor ∷ Style → Maybe Lowering → Search → Units → Search
flooredFor style below search rise =
  beneath style below rise (belowLine style rise search)

-- | The parts found with the object rising the height given, its least
-- | step lowered as a coordination asks, if it does.
placedRising
  ∷ Style
  → Precision
  → Maybe Lowering
  → Search
  → Units
  → Objects
  → Either LayoutFailure (Kept Parts)
placedRising style precision below search rise =
  placed style precision (flooredFor style below search rise)

-- | The parts found for a compound object measured in place, from its
-- | rise there, checked again where it is drawn.
placedInPlace
  ∷ Style
  → Precision
  → Maybe Lowering
  → Search
  → Objects
  → Either LayoutFailure (Kept Parts)
placedInPlace style precision below search objects =
  riseInPlace search objects >>= checkedFrom
  where
  checkedFrom kept =
    checkedInPlace style precision below search kept.value kept.objects

-- | The parts found for a compound object measured in place, found again
-- | from the deeper least step that its rise as drawn asks for, if it
-- | asks for one: the rise re-check. Measured in place, such an object
-- | may rise a few units more at one height than at another, or roughly
-- | than exactly (`Test.Features.LayoutRiseInPlace`, owner ruling R3 of
-- | the continuation). Each run takes the greater rise, and the object
-- | has at most one measuring for each residue of its step and each
-- | precision (`Features.Layout.ObjectCache`), so its rises are finitely
-- | many and the runs end.
checkedInPlace
  ∷ Style
  → Precision
  → Maybe Lowering
  → Search
  → Units
  → Objects
  → Either LayoutFailure (Kept Parts)
checkedInPlace style precision below search rise objects =
  placedRising style precision below search rise objects >>= checked
  where
  checked kept
    | deeperFor kept = rechecked kept
    | otherwise = Right kept
  rechecked kept = checkedInPlace style (withoutSteps precision) below
    search
    (risen kept)
    kept.objects
  risen kept = max rise (riseOf search.input.attachment (drawnObject kept))
  deeperFor kept =
    (flooredFor style below search (risen kept)).input.floor > kept.value.steps
  drawnObject kept = { steps: kept.value.steps, parts: kept.value.object }

-- | How far a compound object rises above its line, measured roughly in
-- | place, through the cache, at the junction's least step.
riseInPlace ∷ Search → Objects → Either LayoutFailure (Kept Units)
riseInPlace search objects =
  risen <$> search.objectAt Rough search.input.floor objects
  where
  risen kept =
    { value: riseOf search.input.attachment kept.value
    , objects: kept.objects
    }

-- | How far the object rises above its line, the phrase hanging from the
-- | attachment.
riseOf ∷ Point → MeasuredObject → Units
riseOf attachment object = lineY <> negateUnits (yOf (minCorner bounds))
  where
  lineY = yOf (stepsFrom attachment object.steps)
  bounds = object.parts.fragment.bounds

-- | The search with its least step lowered as a coordination asks, if it
-- | does (P2-T04b ruling 4, owner ruling R1).
beneath ∷ Style → Maybe Lowering → Units → Search → Search
beneath style below rise search = maybe search lowered below
  where
  input = search.input
  lowered lowering = withFloor
    (loweredFloor style input.attachment rise input.floor lowering)
    search

-- | The search with its least step deep enough that a compound object's
-- | top lies an em / 16 beyond half the heaviest stroke the style has
-- | below the line the phrase hangs from, which may run on past it (P2-T04
-- | ruling 4, owner ruling R2 (a)).
belowLine ∷ Style → Units → Search → Search
belowLine style rise search =
  if rise <= fromInt 0 then search else withFloor deeper search
  where
  deeper = max search.input.floor (stepsBelowLine style rise)

-- | The search with the least step given.
withFloor ∷ Units → Search → Search
withFloor floor search = search { input = search.input { floor = floor } }

yOf ∷ Point → Units
yOf (Point point) = point.y
