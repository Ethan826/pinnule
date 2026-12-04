-- | The objects a phrase measures as a coordination tries step after step
-- | of its junction (`Features.Layout.CoordinationDepth`), kept and reused
-- | by band shift (owner ruling R2, P2-T04b review round 3, F1).
-- |
-- | Step k of the junction puts the object's line at the attachment
-- | moved (3 k, 4 k). Extents are taken in bands of height H fixed to the
-- | page (`Domain.Extent`), and nothing else in layout depends on where a
-- | piece stands but through its bands, so an object measured with its
-- | line at step k + p, where p = H / gcd (H, 4) is the least number of
-- | steps that lowers it by a whole number of bands, 4 p / H, is the one
-- | measured at step k moved (3 p, 4 p), its bands renumbered
-- | (`Domain.Fragment`, `lowerByBands`). So an object is measured in place
-- | at most once for each residue of its step modulo p (H / 4 of them
-- | when 4 divides H, as it does at every size whose band height, a
-- | quarter of the em, is a multiple of 4) and each precision, and every
-- | other step it is asked at is one of those moved. The tests check the
-- | premise by brute force: a coordination laid out with objects so
-- | reused is the one laid out with every object measured in place.
-- |
-- | An exact measuring is kept under the steps given for the phrases in
-- | the object as well (P2-T04b continuation, review round 1, F4). A
-- | phrase given no steps takes them, at each step its object is measured
-- | at exactly, from the rough object kept for that step's residue
-- | (`Features.Layout.PhraseFound`, continuation round 3, F2), so they are
-- | a function of the residue and the bound is p exact measurings in all;
-- | a phrase given steps keeps them throughout.
-- | `Test.Features.LayoutScanBudget` counts the measurings through the
-- | production scan and checks that every exact one's steps are those.
module Features.Layout.ObjectCache
  ( Objects
  , Kept
  , Shifted
  , noObjects
  , keptObject
  , keptShifted
  , measurings
  ) where

import Prelude

import Data.Either (Either)
import Data.Map (Map)
import Data.Map as Map
import Data.Maybe (Maybe(..), maybe')
import Data.Tuple (Tuple(..))
import Domain.Fragment (lowerByBands)
import Domain.Geometry (Offset(..), Units, fromBigInt, toBigInt)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.PhraseObject (MeasuredObject)
import Features.Layout.Precision (Precision(..))
import Features.Layout.Slot (SlotParts)
import Features.Layout.Style (Style, settingsOf)
import Features.Layout.TextBox (slopeFall, slopeRun)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | The objects measured in place, one for each precision, as the steps
-- | of the phrases nested in it given or none, and each residue of the
-- | step modulo the period; and how many times an object has been
-- | measured in place at each precision, which the tests hold to the
-- | budget (owner ruling R2).
newtype Objects = Objects { kept ∷ Map Key MeasuredObject, counts ∷ Counts }

type Key = Tuple (Maybe (Array Units)) BigInt

-- | How many times an object has been measured in place, roughly and
-- | exactly.
type Counts = { rough ∷ Int, exact ∷ Int }

-- | A value, and the objects measured so far.
type Kept a = { value ∷ a, objects ∷ Objects }

-- | An object as kept, and how far it moves to the step asked for: a
-- | whole number of bands down, by the offset.
type Shifted = { object ∷ MeasuredObject, bands ∷ BigInt, offset ∷ Offset }

-- | The steps that lower an object by a whole number of bands, and that
-- | number.
type Period = { steps ∷ BigInt, bands ∷ BigInt }

-- | Nothing measured yet.
noObjects ∷ Objects
noObjects = Objects { kept: Map.empty, counts: { rough: 0, exact: 0 } }

-- | The object at the precision with its line at the step: one measured
-- | at a step of the same residue moved there, or else measured in place
-- | by the function given and kept.
keptObject
  ∷ Style
  → (Precision → Units → Either LayoutFailure MeasuredObject)
  → Precision
  → Units
  → Objects
  → Either LayoutFailure (Kept MeasuredObject)
keptObject style measure precision steps objects =
  moved <$> keptShifted style measure precision steps objects
  where
  moved kept = { value: movedBy steps kept.value, objects: kept.objects }

-- | The object kept for the precision and the step's residue, measured
-- | in place by the function given and kept if none was, with how far it
-- | moves to the step: what `keptObject` moves, which a caller needing
-- | only part of it can move alone. The measuring is a function run only
-- | when nothing is kept for the key (`maybe'`): a value bound in the
-- | `where` would be computed at every lookup, kept or not (P2-T04b
-- | review round 4, F1).
keptShifted
  ∷ Style
  → (Precision → Units → Either LayoutFailure MeasuredObject)
  → Precision
  → Units
  → Objects
  → Either LayoutFailure (Kept Shifted)
keptShifted style measure precision steps (Objects objects) =
  maybe' measuredNow (pure <<< reused) (Map.lookup key objects.kept)
  where
  period = periodOf style
  key = Tuple (hintsOf precision) (residueOf period steps)
  measuredNow _ = keptWith <$> measure precision steps
  keptWith object =
    { value: shiftTo period steps object
    , objects: Objects
        { kept: Map.insert key object objects.kept
        , counts: countedAt precision objects.counts
        }
    }
  reused object =
    { value: shiftTo period steps object, objects: Objects objects }

-- | How many times an object has been measured in place at each
-- | precision.
measurings ∷ Objects → Counts
measurings (Objects objects) = objects.counts

-- | The counts with one more measuring at the precision.
countedAt ∷ Precision → Counts → Counts
countedAt precision counts = case precision of
  Rough → roughCounted counts
  Exact _ → exactCounted counts

-- | The counts with one more rough measuring.
roughCounted ∷ Counts → Counts
roughCounted counts = counts { rough = counts.rough + 1 }

-- | The counts with one more exact measuring.
exactCounted ∷ Counts → Counts
exactCounted counts = counts { exact = counts.exact + 1 }

-- | The steps given for the phrases nested in the object, if any are.
hintsOf ∷ Precision → Maybe (Array Units)
hintsOf precision = case precision of
  Rough → Nothing
  Exact steps → Just steps

-- | p = H / gcd (H, 4) steps lower an object 4 p / H bands.
periodOf ∷ Style → Period
periodOf style = { steps: height / common, bands: fall / common }
  where
  height = toBigInt (settingsOf style).bandHeight
  fall = BigInt.fromInt slopeFall
  common = gcd height fall

-- | The step's residue modulo the period, from 0 to the period less one.
residueOf ∷ Period → Units → BigInt
residueOf period steps = mod (mod (toBigInt steps) size + size) size
  where
  size = period.steps

-- | The object measured at a step of the same residue, and how far it
-- | moves to the step given: a whole number of periods down or up the
-- | slant.
shiftTo ∷ Period → Units → MeasuredObject → Shifted
shiftTo period steps object =
  { object, bands: periods * period.bands, offset }
  where
  periods = (toBigInt steps - toBigInt object.steps) / period.steps
  across = periods * period.steps
  offset = Offset
    { x: fromBigInt (across * BigInt.fromInt slopeRun)
    , y: fromBigInt (across * BigInt.fromInt slopeFall)
    }

-- | The object moved as far as given, to the step given.
movedBy ∷ Units → Shifted → MeasuredObject
movedBy steps shifted = { steps, parts: lowered shifted.object.parts }
  where
  lowered = slotLowered shifted.bands shifted.offset

-- | Each fragment of a slot's parts moved by the offset, a whole number
-- | of bands down.
slotLowered ∷ BigInt → Offset → SlotParts → SlotParts
slotLowered bands offset parts =
  { fragment: moved parts.fragment
  , words: moved parts.words
  , branches: map moved parts.branches
  }
  where
  moved = lowerByBands bands offset
