-- | One slot measured as a fragment (T03 ruling 6), its origin at the
-- | left end of its stretch of baseline. The words, joined by spaces, sit
-- | on the line, their baseline the text gap above its centre so their
-- | descenders cross it (T04b ruling 1), after the word padding. The slants
-- | hang in the order given, the first under the start of the words and
-- | each next one `attachmentSpacing` further on. The stretch is long
-- | enough for the words and for every attachment point, with the padding
-- | at each end. The slot's extent is that of its words and slants; its
-- | stretch is part of the clause's baseline and occupies nothing.
module Features.Layout.Slot (slotFragment) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Foldable (foldl)
import Data.Maybe (fromMaybe)
import Data.String (joinWith)
import Data.Traversable (sequence)
import Domain.Diagram (Branch(..), Slot)
import Domain.Extent (extentOf, noExtent)
import Domain.Fragment (Anchors, Fragment, overlayAll, shift)
import Domain.Geometry (Point(..), Units, boxOf, fromInt, negateUnits)
import Domain.Primitive (Primitive(..), rightward)
import Features.Layout.Slant (attachmentSpacing, slantFragment)
import Features.Layout.Style (Style, settingsOf, sizeOf)
import Domain.TextMetrics (Unmeasurable)
import Features.Layout.TextBox (TextSize, levelTextBox, levelTextPolygon)

-- | The left end of a slot's stretch, its origin.
origin ∷ Point
origin = onLine (fromInt 0)

-- | The slot, or the first character of its words or of a slant's word
-- | that the font cannot measure.
slotFragment ∷ Style → Slot → Either Unmeasurable Fragment
slotFragment style slot = ado
  size ← sizeOf style text
  slants ← sequence placed
  in slotOf style text positions size slants
  where
  text = joinWith " " (NonEmptyArray.toArray slot.words)
  positions = attachmentPositions style slot.branches
  placed = Array.zipWith (placedSlant style) positions slot.branches

-- | The stretch, the words on it and the slants placed along it.
slotOf
  ∷ Style → String → Array Units → TextSize → Array Fragment → Fragment
slotOf style text positions size slants = overlayAll anchors
  (NonEmptyArray.cons' stretch (Array.cons words slants))
  where
  end = onLine (stretchLength style size.advance positions)
  anchors =
    { left: origin
    , right: end
    , attachments: map onLine positions
    , marked: markedEnds style size.advance positions
    }
  stretch =
    { bounds: boxOf origin end, anchors, primitives: [], extent: noExtent }
  words = wordsFragment style anchors size text

-- | The words on the line, their baseline the text gap above its centre,
-- | after the padding.
wordsFragment ∷ Style → Anchors → TextSize → String → Fragment
wordsFragment style anchors size text =
  { bounds: levelTextBox size start
  , anchors
  , primitives: [ LabelPrimitive label ]
  , extent: extentOf settings.bandHeight (levelTextPolygon size start)
  }
  where
  settings = settingsOf style
  start = Point
    { x: settings.wordPadding, y: negateUnits settings.textGap }
  label =
    { text, start, fontSize: settings.fontSize, direction: rightward }

-- | Padding, then the longer of the words and the span of the attachment
-- | points, then padding.
stretchLength ∷ Style → Units → Array Units → Units
stretchLength style advance positions =
  max (padding <> advance <> padding) (lastPosition <> padding)
  where
  padding = (settingsOf style).wordPadding
  lastPosition = fromMaybe padding (Array.last positions)

-- | The first and last of the words' ends and the attachment points:
-- | what the slot marks on its line, without the padding beyond them.
markedEnds ∷ Style → Units → Array Units → { first ∷ Point, last ∷ Point }
markedEnds style advance positions =
  { first: onLine (foldl min wordsStart positions)
  , last: onLine (foldl max (wordsStart <> advance) positions)
  }
  where
  wordsStart = (settingsOf style).wordPadding

-- | Where each slant attaches along the slot: the first at the padding,
-- | each next one `attachmentSpacing` after the one before.
attachmentPositions ∷ Style → Array Branch → Array Units
attachmentPositions style branches = Array.scanl append (fromInt 0)
  (Array.mapWithIndex (spacingBefore style) branches)

spacingBefore ∷ Style → Int → Branch → Units
spacingBefore style index (Slant slant) =
  if index == 0 then padding else spacing
  where
  padding = (settingsOf style).wordPadding
  spacing = attachmentSpacing style slant.role

placedSlant ∷ Style → Units → Branch → Either Unmeasurable Fragment
placedSlant style position (Slant slant) =
  shift position <$> slantFragment style slant

onLine ∷ Units → Point
onLine x = Point { x, y: fromInt 0 }
