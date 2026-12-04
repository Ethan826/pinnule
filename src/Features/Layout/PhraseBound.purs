-- | A part of what a phrase hung from a step of its junction surely
-- | draws, known without hanging it (owner ruling R2 of the P2-T04b
-- | continuation): its object as the search measures it there, moved
-- | right by no more than its inset. A coordination's depth scan
-- | (`Features.Layout.CoordinationDepth`) uses it to pass a step whose
-- | gap that part alone already makes too wide.
-- |
-- | It is known only where the junction surely takes the step asked: the
-- | object's rise is known beforehand (a slot, or a fork measured once at
-- | the origin, not one measured in place, whose rise is checked again
-- | where it is drawn), the phrase has no adverb of its own, it is drawn
-- | roughly or exactly with no steps given, and the step is the least
-- | from which the search starts and which it takes whatever is drawn
-- | there (`Features.Layout.Junction`, `takesStep`). The search then
-- | measures its object at that step, roughly through the cache, and,
-- | drawing exactly, exactly at the steps the rough object records for
-- | the phrases in it (`Features.Layout.PhraseFound`); the phrase draws
-- | that object moved right by at least its inset
-- | (`Features.Layout.PhraseParts`), so in every band of the object's
-- | extent so moved the phrase's extent reaches at least as far right.
-- | The measurings are the cache's own, the ones hanging the phrase there
-- | would make.
module Features.Layout.PhraseBound
  ( objectWithin
  ) where

import Prelude

import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Domain.Extent (Extent, noExtent)
import Domain.Geometry (Offset(..), Units)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Junction (takesStep)
import Features.Layout.Lowering (Contained, Lowering(..))
import Features.Layout.ObjectCache (Kept, Objects, Shifted)
import Features.Layout.PhraseFound (Search)
import Features.Layout.PhraseParts (leastObjectShift)
import Features.Layout.PhraseSearch (flooredFor)
import Features.Layout.Precision (Precision(..))
import Features.Layout.Style (Style)

-- | What a phrase drawn at the precision, its object rising the height
-- | given if that is known, with no adverb of its own if `plain`, its
-- | preposition's word occupying the extent given wherever its junction
-- | is, surely draws hung from the step, if that can be known; with the
-- | objects measured so far.
objectWithin
  ∷ Style
  → Precision
  → Maybe Units
  → { plain ∷ Boolean, word ∷ Extent }
  → Search
  → Units
  → Objects
  → Either LayoutFailure (Kept (Maybe Contained))
objectWithin style precision rise phrase search steps objects = case rise of
  Just height | phrase.plain && takenAt height →
    objectWithWord style precision phrase.word search steps objects
  _ → unknown objects
  where
  takenAt height = takesStep style (floored height).input steps
  floored = flooredFor style (Just (FromStep steps)) search

-- | The object the search draws at the step, with the preposition's
-- | word's extent as its fixed part.
objectWithWord
  ∷ Style
  → Precision
  → Extent
  → Search
  → Units
  → Objects
  → Either LayoutFailure (Kept (Maybe Contained))
objectWithWord style precision word search steps objects =
  withWord word <$> objectAtStep style precision search steps objects

-- | Nothing known, with the objects measured so far.
unknown ∷ Objects → Either LayoutFailure (Kept (Maybe Contained))
unknown objects = Right { value: Nothing, objects }

-- | The object the search draws at the step, at the precision, moved
-- | right by its inset alone, or nothing for a precision whose steps are
-- | given.
objectAtStep
  ∷ Style
  → Precision
  → Search
  → Units
  → Objects
  → Either LayoutFailure (Kept (Maybe Contained))
objectAtStep style precision search steps objects = case precision of
  Rough → roughAt style search steps objects
  Exact [] → roughThenExact style search steps objects
  Exact _ → unknown objects

-- | The object measured roughly at the step.
roughAt
  ∷ Style
  → Search
  → Units
  → Objects
  → Either LayoutFailure (Kept (Maybe Contained))
roughAt style search steps objects =
  containedAt style search <$> search.shiftedAt Rough steps objects

-- | The object measured exactly at the step, the phrases in it at the
-- | steps its rough measuring there records.
roughThenExact
  ∷ Style
  → Search
  → Units
  → Objects
  → Either LayoutFailure (Kept (Maybe Contained))
roughThenExact style search steps objects = do
  rough ← search.shiftedAt Rough steps objects
  exact ← search.shiftedAt (Exact (junctionsOf rough.value)) steps
    rough.objects
  pure (containedAt style search exact)

junctionsOf ∷ Shifted → Array Units
junctionsOf shifted = shifted.object.parts.fragment.junctions

-- | The object's extent, moved as the cache moves it and right by the
-- | object's least shift.
containedAt ∷ Style → Search → Kept Shifted → Kept (Maybe Contained)
containedAt style search kept =
  { value: Just
      { extent: kept.value.object.parts.fragment.extent
      , bands: kept.value.bands
      , along: alongOf kept.value.offset
          <> leastObjectShift style search.input.role
      , fixed: noExtent
      }
  , objects: kept.objects
  }

-- | The part known with the preposition's word's extent as its fixed
-- | part, which the phrase draws wherever its junction is.
withWord ∷ Extent → Kept (Maybe Contained) → Kept (Maybe Contained)
withWord word kept = kept { value = map withFixed kept.value }
  where
  withFixed part = part { fixed = word }

alongOf ∷ Offset → Units
alongOf (Offset offset) = offset.x
