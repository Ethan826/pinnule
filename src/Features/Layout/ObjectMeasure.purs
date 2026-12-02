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
module Features.Layout.ObjectMeasure
  ( MeasurePart
  , ObjectMeasure
  , objectMeasure
  ) where

import Prelude

import Data.Either (Either)
import Domain.Diagram (Part(..))
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , fromInt
  , minCorner
  , negateUnits
  )
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.PhraseLine (stepsFrom)
import Features.Layout.PhraseObject (MeasuredObject)
import Features.Layout.Precision (Precision, objectPrecision)
import Features.Layout.Slot (SlotParts, movedSlot)
import Features.Layout.Style (Style)

-- | How a part is measured at a precision, its line's left end at the
-- | point given.
type MeasurePart =
  Precision → Point → Part → Either LayoutFailure SlotParts

-- | How far the object rises above its horizontal, and the object with
-- | the junction at a step, measured at a precision.
type ObjectMeasure =
  { rise ∷ Units
  , objectAt ∷ Precision → Units → Either LayoutFailure MeasuredObject
  }

origin ∷ Point
origin = Point { x: fromInt 0, y: fromInt 0 }

-- | The object of a phrase drawn at the precision given, hanging from the
-- | attachment: a slot measured afresh at each step, rising nothing; a
-- | fork measured once at the origin, then moved.
objectMeasure
  ∷ Style
  → MeasurePart
  → Precision
  → Point
  → Part
  → Either LayoutFailure ObjectMeasure
objectMeasure style measure precision attachment object = case object of
  Plain _ → pure (slotMeasure measure attachment object)
  Forked _ → measuredFork style measure precision attachment object

-- | A fork measured once at the origin, at the precision for the object
-- | of a phrase drawn at the precision given; a function, so that a slot
-- | is never measured this way (a value in a where would be).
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
slotMeasure measure attachment object = { rise: fromInt 0, objectAt }
  where
  objectAt within steps = { steps, parts: _ } <$> measure within
    (stepsFrom attachment steps)
    object

-- | A fork measured at the origin: its rise, and it moved to each step.
forkMeasure ∷ Style → Point → SlotParts → ObjectMeasure
forkMeasure style attachment parts =
  { rise: negateUnits (yOf (minCorner parts.fragment.bounds))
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
