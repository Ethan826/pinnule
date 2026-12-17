-- | The search for a phrase's junction step (`Features.Layout.Junction`)
-- | against what the phrase draws, measuring the phrase at as few steps
-- | as it can, since measuring it measures every phrase nested in its
-- | object, each with its own search (review round 3, F1).
-- |
-- | The caller supplies the horizontal's end (from the object's branches
-- | and its fit to the right), the words' start, and the slant's end.
-- | `PhraseFound` measures the object roughly at `firstTried` and shifts
-- | it to the other candidates. At the step found it measures the object
-- | in place and checks it with `junctionPartsAt`, preserving the floor.
-- | If that check moves the junction, it measures the object again at
-- | the new step (review round 4, F2).
-- |
-- | The first model draws the horizontal only as far as the inset, the
-- | words and their trailing padding. The upper bound lets the box of
-- | the preposition clear the horizontal, its corner and the object's
-- | words along the upright axis. At that depth the slant also clears
-- | the object's words across the slant, regardless of the horizontal's
-- | length or how far right the words have moved.
-- |
-- | A model says whether every margin would hold at a step: what the
-- | phrase draws at a step where it was measured, moved down or up the
-- | slant unchanged, or before any measuring, the least it can draw. The
-- | candidate is the first step at which the model holds, found by binary
-- | search (Knuth, The Art of Computer Programming, vol. 3, section
-- | 6.2.1) between the least step not known to fail and the highest step
-- | to try: the least step measured at which every margin held, or the
-- | step at which every margin holds whatever is drawn. The phrase is
-- | measured at the candidate. If every margin holds as drawn there, it
-- | becomes the highest step to try and its drawing the model; otherwise
-- | every step to it is known to fail, and its drawing becomes the model
-- | until a step that holds has been measured. Each measuring narrows the
-- | steps between the two, so the search ends, and it ends at a measured
-- | step at which every margin holds as drawn when, with that drawing
-- | moved up, no step after the last measured to fail holds. Where moving
-- | the junction leaves what the phrase draws as it was, the model is
-- | exact, and one or two measurings find the first step.
-- |
-- | Should a step at which every margin holds whatever is drawn fail as
-- | drawn, the search walks on down from it, a step at a time.
module Features.Layout.JunctionSearch
  ( Probe
  , Range
  , searched
  , firstCandidate
  , onward
  ) where

import Prelude

import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import Domain.Geometry (Units, divideRoundingDown, fromInt, negateUnits)

-- | How the phrase is measured at a step, whether every margin holds as
-- | drawn for what is measured, and the model its drawing gives.
type Probe e a =
  { measuredAt ∷ Units → Either e a
  , clear ∷ a → Boolean
  , modelOf ∷ a → Units → Boolean
  }

-- | The least step not known to fail, the highest step to try, the parts
-- | measured there if every margin held as drawn, and the model.
type Range a =
  { low ∷ Units, top ∷ Units, known ∷ Maybe a, model ∷ Units → Boolean }

-- | The parts measured at the junction, or the first failure to measure.
searched ∷ ∀ e a. Probe e a → Range a → Either e a
searched probe range = picked probe range (firstCandidate range)

-- | The first step from the least not known to fail to the highest to
-- | try at which the model holds: where the search measures next.
firstCandidate ∷ ∀ a. Range a → Units
firstCandidate range = firstHolding range.model range.low range.top

-- | The parts at the step given if every margin holds there as drawn,
-- | otherwise at the first one after it that does; a loop, each step a
-- | call in tail position. A failure, or parts that hold, are the result
-- | as measured, so no arm rebuilds the `Either`.
onward ∷ ∀ e a. Probe e a → Units → Either e a
onward probe steps = case probe.measuredAt steps of
  Right parts | not (probe.clear parts) → onward probe (nextStep steps)
  measured → measured

-- | The parts known at the top if the model's first step is the top,
-- | otherwise those the phrase measured at the candidate leads to.
picked ∷ ∀ e a. Probe e a → Range a → Units → Either e a
picked probe range candidate = case range.known of
  Just parts | candidate == range.top → Right parts
  _ → tried probe range candidate

-- | The range narrowed by what the phrase measures at the candidate.
tried ∷ ∀ e a. Probe e a → Range a → Units → Either e a
tried probe range candidate = probe.measuredAt candidate >>= narrowed
  where
  narrowed parts
    | probe.clear parts = searched probe (holding probe range candidate parts)
    | candidate >= range.top = onward probe (nextStep candidate)
    | otherwise = searched probe (failing probe range candidate parts)

-- | The range with the candidate the highest step to try, its drawing
-- | the model.
holding ∷ ∀ e a. Probe e a → Range a → Units → a → Range a
holding probe range candidate parts = range
  { top = candidate, known = Just parts, model = probe.modelOf parts }

-- | The range with every step to the candidate known to fail, the model
-- | that of the parts known at the top, or else of the candidate's.
failing ∷ ∀ e a. Probe e a → Range a → Units → a → Range a
failing probe range candidate parts = range
  { low = nextStep candidate
  , model = probe.modelOf (maybe parts identity range.known)
  }

-- | The first step from `low` to `high` at which the model holds, or
-- | `high`.
firstHolding ∷ (Units → Boolean) → Units → Units → Units
firstHolding model low high
  | low >= high = high
  | otherwise = halved model low high (middleOf low high)

-- | The search's next half: up to the middle step when the model holds
-- | there, past it otherwise.
halved ∷ (Units → Boolean) → Units → Units → Units → Units
halved model low high middle
  | model middle = firstHolding model low middle
  | otherwise = firstHolding model (nextStep middle) high

-- | The step halfway from `low` to `high`, rounded down.
middleOf ∷ Units → Units → Units
middleOf low high = low <> divideRoundingDown (high <> negateUnits low) 2

nextStep ∷ Units → Units
nextStep steps = steps <> fromInt 1
