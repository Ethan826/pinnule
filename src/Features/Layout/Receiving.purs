-- | G4a rulings 8 and 10: room for the figure's landing and the first
-- | attachment, preserving the placement of exceptional objects.
module Features.Layout.Receiving (receivingWidth, receivingShift) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe, maybe, maybe')
import Domain.Diagram (Part(..), PhraseBranch)
import Domain.Geometry (Point(..), Units, negateUnits)
import Features.Layout.AdverbPlacing (Figure, receivingInset)
import Features.Layout.ObjectCenter (centerableSlot)
import Features.Layout.Slot (SlotParts)
import Features.Layout.Style (Style)

receivingWidth ∷ Style → SlotParts → Maybe Figure → Units
receivingWidth style object = maybe mempty width
  where
  width figure = xOf figure.landing <> receivingInset style
    <> negateUnits (xOf object.fragment.anchors.left)

receivingShift ∷ Style → PhraseBranch → SlotParts → Figure → Units
receivingShift style phrase object figure = maybe' exceptional firstAttachment
  (centerableSlot phrase)
  where
  anchors = object.fragment.anchors
  minimum = xOf figure.landing <> receivingInset style
  before point = minimum <> negateUnits (xOf point)
  exceptional _ = max (before anchors.right) attachment
  attachment = case phrase.object of
    Forked fork | not (Array.null fork.shared) → before anchors.marked.first
    _ → maybe mempty before (Array.head anchors.attachments)
  firstAttachment _ = maybe mempty before (Array.head anchors.attachments)

xOf ∷ Point → Units
xOf (Point point) = point.x
