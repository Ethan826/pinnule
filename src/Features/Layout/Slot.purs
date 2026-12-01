-- | One slot measured as a fragment (T03 ruling 6), its origin at the
-- | left end of its stretch of baseline. The words, joined by spaces, sit
-- | on the line, their baseline the text gap above its centre so their
-- | descenders cross it (T04b ruling 1), after the word padding. The slants
-- | hang in the order given, the first under the start of the words and
-- | each next one `attachmentSpacing` further on, or, once a slant with
-- | dependents has come, as far on as their extents need
-- | (`placedBranches`). The stretch is long enough for the words and for
-- | every attachment point, with the padding at each end. The slot's
-- | extent is that of its words and branches; its stretch is part of the
-- | clause's baseline and occupies nothing.
module Features.Layout.Slot (slotFragment) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Foldable (foldl)
import Data.FoldableWithIndex (foldlWithIndex)
import Data.Maybe (fromMaybe, maybe)
import Data.String (joinWith)
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..), fst)
import Domain.Diagram (Branch(..), Slot)
import Domain.Extent (Extent, extentOf, fit, merge, noExtent)
import Domain.Fragment (Anchors, Fragment, overlayAll, shift)
import Domain.Geometry (Point(..), Units, boxOf, fromInt, negateUnits)
import Domain.Primitive (Primitive(..), rightward)
import Domain.TextMetrics (Unmeasurable)
import Features.Layout.Branch (branchFragment, hasDependents)
import Features.Layout.Slant (attachmentSpacing)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm, sizeOf)
import Features.Layout.TextBox (TextSize, levelTextBox, levelTextPolygon)

-- | The branches placed so far: where each attaches, each moved there,
-- | their merged extent, and whether any has dependents.
type Placed =
  { positions ∷ Array Units
  , fragments ∷ Array Fragment
  , extent ∷ Extent
  , nested ∷ Boolean
  }

-- | The left end of a slot's stretch, its origin.
origin ∷ Point
origin = onLine (fromInt 0)

-- | The slot, or the first character of its words or of a slant's word
-- | that the font cannot measure.
slotFragment ∷ Style → Slot → Either Unmeasurable Fragment
slotFragment style slot = ado
  size ← sizeOf style text
  measured ← traverse (branchFragment style) slot.branches
  in placedOn size (placedBranches style (Array.zip slot.branches measured))
  where
  text = joinWith " " (NonEmptyArray.toArray slot.words)
  placedOn size placed = slotOf style text placed.positions size
    placed.fragments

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

-- | Where each branch attaches along the slot, and the branch moved
-- | there (P2-T02 ruling 5). The first attaches at the padding. While no
-- | slant so far has dependents, each next one attaches
-- | `attachmentSpacing` after the one before, as in Phase 1. From the
-- | first slant with dependents on, each attaches at the larger of that
-- | and Kennedy's fit of its whole extent after the merged extent of the
-- | branches before it, an em / 16 apart, the hair text keeps from a
-- | stroke (T04b ruling 1): a dependent hangs toward the previous
-- | branch, whose word lies there. A slot with no dependents anywhere
-- | merges and fits no extent at all (review round 3, F3).
placedBranches ∷ Style → Array (Tuple Branch Fragment) → Placed
placedBranches style branches =
  foldlWithIndex (placeNext style slotNested) nothingPlaced branches
  where
  slotNested = Array.any (hasDependents <<< fst) branches
  nothingPlaced =
    { positions: [], fragments: [], extent: noExtent, nested: false }

-- | The next branch placed; its extent merged only in a slot where some
-- | branch has dependents, which alone fits extents.
placeNext
  ∷ Style → Boolean → Int → Placed → Tuple Branch Fragment → Placed
placeNext style slotNested index placed (Tuple branch fragment) =
  { positions: Array.snoc placed.positions position
  , fragments: Array.snoc placed.fragments moved
  , extent: mergedExtent
  , nested
  }
  where
  nested = placed.nested || hasDependents branch
  position = positionOf style index placed nested branch fragment
  moved = shift position fragment
  mergedExtent
    | slotNested = merge placed.extent moved.extent
    | otherwise = placed.extent

-- | Where the branch attaches: the padding for the first, otherwise the
-- | spacing after the one before, and once a slant with dependents has
-- | come no earlier than its fit, which only then is computed.
positionOf
  ∷ Style → Int → Placed → Boolean → Branch → Fragment → Units
positionOf style index placed nested (Slant slant) fragment =
  if index == 0 then settings.wordPadding else afterPrevious
  where
  afterPrevious = if nested then fittedAfter spaced else spaced
  settings = settingsOf style
  previous = fromMaybe (fromInt 0) (Array.last placed.positions)
  spaced = previous <> attachmentSpacing style slant.role
  fittedAfter least = maybe least (max least)
    (fit (sixteenthOfEm settings) placed.extent fragment.extent)

onLine ∷ Units → Point
onLine x = Point { x, y: fromInt 0 }
