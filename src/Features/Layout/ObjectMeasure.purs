-- | How a phrase's object is measured at each junction step its search
-- | tries (`Features.Layout.Phrase`), and how far it rises above its
-- | horizontal. A slot is measured with its line at the step, as P2-T03
-- | ruling 5 has it. A compound object is a fork, which is measured at the
-- | origin and moved wherever it stands (`Features.Layout.Branch`), so it
-- | is measured once, at the phrase's precision, and that one measuring
-- | gives its rise and is moved to every step, rough or exact (review
-- | round 1, F1): each fork in a chain of phrases is measured once, so
-- | the work grows with the chain's depth, not as a power of it. The
-- | steps found for the phrases nested in it are handed on through the
-- | fork (`Features.Layout.Precision`).
-- |
-- | A fork that holds coordinated modifiers (`Features.Layout.InPlace`)
-- | is measured instead as a slot is, in place at each step, its apex on
-- | the object's line there (`Features.Layout.ForkPlaced`), so that its
-- | coordinations are measured at the height they are drawn (P2-T04b
-- | review round 4, F2); at most once for each residue of the step, as
-- | every object is (`Features.Layout.ObjectCache`). Its rise is not
-- | known before it is measured: the search takes it from the object
-- | measured in place, through the cache (`Features.Layout.PhraseSearch`;
-- | continuation round 2, F1), never from a measuring outside it, and
-- | checks it again where the object is drawn, since it can differ there
-- | by a few units (`Test.Features.LayoutRiseInPlace`, owner ruling R3 of
-- | the continuation).
module Features.Layout.ObjectMeasure
  ( MeasurePart
  , ObjectMeasure
  , objectMeasure
  ) where

import Prelude

import Data.Either (Either)
import Data.Maybe (Maybe(..), isJust)
import Domain.Diagram (Part(..))
import Domain.Diagram.Appositive (compoundOf)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , fromInt
  , minCorner
  , negateUnits
  )
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.InPlace (partHolds)
import Features.Layout.PhraseLine (stepsFrom)
import Features.Layout.PhraseObject (MeasuredObject)
import Features.Layout.Precision (Precision, objectPrecision)
import Features.Layout.Slot (SlotParts, movedSlot)
import Features.Layout.Style (Style)

-- | How a part is measured at a precision, its line's left end at the
-- | point given.
type MeasurePart =
  Precision → Point → Part → Either LayoutFailure SlotParts

-- | How far the object rises above its horizontal, if that is known
-- | before it is measured where it stands, and the object with the
-- | junction at a step, measured at a precision.
type ObjectMeasure =
  { rise ∷ Maybe Units
  , objectAt ∷ Precision → Units → Either LayoutFailure MeasuredObject
  }

origin ∷ Point
origin = Point { x: fromInt 0, y: fromInt 0 }

-- | The object of a phrase drawn at the precision given, hanging from the
-- | attachment: a slot measured afresh at each step, rising nothing; a
-- | fork that holds coordinated modifiers measured afresh at each step,
-- | its rise taken from it so measured; any other fork measured once at
-- | the origin, then moved. A slot with a compound appositive rises as a
-- | fork does, and is measured as one (P2-T05b ruling 4).
objectMeasure
  ∷ Style
  → MeasurePart
  → Precision
  → Point
  → Part
  → Either LayoutFailure ObjectMeasure
objectMeasure style measure precision attachment object
  | not (rises object) = pure (slotMeasure measure attachment object)
  | partHolds object = pure (inPlaceFork measure attachment object)
  | otherwise = measuredFork style measure precision attachment object

-- | Whether the object rises above its horizontal as a fork does: a fork,
-- | or a slot with a compound appositive (P2-T05b ruling 4).
rises ∷ Part → Boolean
rises object = case object of
  Plain slot → isJust (compoundOf slot)
  Forked _ → true

-- | A fork measured afresh with its apex on the line at each step, its
-- | rise known only once it is so measured.
inPlaceFork ∷ MeasurePart → Point → Part → ObjectMeasure
inPlaceFork measure attachment object =
  (slotMeasure measure attachment object) { rise = Nothing }

-- | A fork measured once at the origin, at the precision for the object
-- | of a phrase drawn at the precision given.
measuredFork
  ∷ Style
  → MeasurePart
  → Precision
  → Point
  → Part
  → Either LayoutFailure ObjectMeasure
measuredFork style measure precision attachment object =
  forkMeasure style attachment
    <$> measure (objectPrecision precision) origin object

-- | A slot measured afresh with its line at each step, rising nothing.
slotMeasure ∷ MeasurePart → Point → Part → ObjectMeasure
slotMeasure measure attachment object =
  { rise: Just (fromInt 0), objectAt }
  where
  objectAt within steps = { steps, parts: _ } <$> measure within
    (stepsFrom attachment steps)
    object

-- | A fork measured at the origin: its rise, and it moved to each step.
forkMeasure ∷ Style → Point → SlotParts → ObjectMeasure
forkMeasure style attachment parts =
  { rise: Just (negateUnits (yOf (minCorner parts.fragment.bounds)))
  , objectAt: movedAt
  }
  where
  movedAt _ steps = pure { steps, parts: movedTo steps }
  movedTo steps = movedSlot style (offsetTo (stepsFrom attachment steps))
    parts

offsetTo ∷ Point → Offset
offsetTo (Point point) = Offset point

yOf ∷ Point → Units
yOf (Point point) = point.y
