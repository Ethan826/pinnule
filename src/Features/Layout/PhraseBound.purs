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
-- | would make. G2c first uses the minimum line and word extent at the
-- | same step. This bound can pass a step without measuring the object.
-- |
-- | The preposition's word is part of it too, where the phrase draws it
-- | with the junction at that step: on a longer slant further down than
-- | where the search checks it (G4e, `Features.Layout.PrepositionPlace`).
-- | The caller gives the word's extent as a function of the step.
module Features.Layout.PhraseBound
  ( objectWithin
  ) where

import Prelude

import Data.Either (Either(..))
import Data.Foldable (foldl)
import Data.Maybe (Maybe(..))
import Domain.Extent (Extent, extentOf, merge, noExtent)
import Domain.Geometry (Offset(..), Units, displace, negateUnits, times)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Junction (takesStep)
import Features.Layout.Lowering (Contained, Lowering(..))
import Features.Layout.ObjectCache (Kept, Objects, Shifted)
import Features.Layout.ObjectInset (objectInset)
import Features.Layout.PhraseFound (Search)
import Features.Layout.PhraseLine (lineFragments, stepsFrom, tailSteps)
import Features.Layout.PhraseParts (leastObjectShift)
import Features.Layout.PhraseSearch (flooredFor)
import Features.Layout.Precision (Precision(..))
import Features.Layout.Style (Style, settingsOf, textGapFor)
import Features.Layout.TextBox (levelTextPolygon)

-- | What a phrase drawn at the precision, its object rising the height
-- | given if that is known, with no adverb of its own if `plain`, its
-- | preposition's word occupying the extent given for its junction's
-- | step, surely draws hung from the step, if that can be known; with
-- | the objects measured so far.
objectWithin
  ∷ Style
  → Precision
  → Maybe Units
  → { plain ∷ Boolean, centered ∷ Boolean, word ∷ Units → Extent }
  → Search
  → (Contained → Boolean)
  → Units
  → Objects
  → Either LayoutFailure (Kept (Maybe Contained))
objectWithin style precision rise phrase search rulesOut steps objects =
  case rise of
    Just height | phrase.plain && takenAt height → knownLine steps
    _ → unknown objects
  where
  takenAt height = takesStep style (floored height).input steps
  floored = flooredFor style (Just (FromStep steps)) search
  knownLine step = withKnownLine
    (merge (phrase.word step) (leastLines style search phrase.centered step))
  withKnownLine extent
    | rulesOut (fixedPart extent) = ruled extent
    | otherwise = objectWithWord style precision extent search steps objects
  ruled extent = pure { value: Just (fixedPart extent), objects }

-- | This prefix of the line follows from the step and the minimum word
-- | inset. If it already rules out the step, the object's nested
-- | branches do not need to be measured.
leastLines ∷ Style → Search → Boolean → Units → Extent
leastLines style search centered steps = foldl merge words
  (map _.extent lines)
  where
  input = search.input
  junction = stepsFrom input.attachment steps
  reach = if centered then centeredReach style search else mempty
  end = displace junction (Offset { x: reach, y: mempty })
  wordStart = displace junction
    ( Offset
        { x: objectInset style input.role
        , y: negateUnits (textGapFor style input.role)
        }
    )
  words = if centered then minimumWords input.object else noExtent
  minimumWords size = extentOf (settingsOf style).bandHeight
    (levelTextPolygon size wordStart)
  lines = lineFragments style input.role
    { attachment: input.attachment
    , junction
    , slantEnd: stepsFrom input.attachment (steps <> tailSteps style)
    , end
    }

centeredReach ∷ Style → Search → Units
centeredReach style search = times 2 inset <> search.input.object.advance
  where
  inset = objectInset style search.input.role

fixedPart ∷ Extent → Contained
fixedPart fixed = { extent: noExtent, bands: zero, along: mempty, fixed }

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
