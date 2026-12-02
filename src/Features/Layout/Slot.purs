-- | One slot measured as a fragment (T03 ruling 6), its origin at the
-- | left end of its stretch of line, which lies at the height given: the
-- | clause's baseline, or a phrase's horizontal lowered to its junction
-- | (P2-T03 ruling 5), so that every shape is measured in the bands it
-- | occupies where it is drawn. The words, joined by spaces, sit on the
-- | line, their baseline the text gap above its centre so their
-- | descenders cross it (T04b ruling 1), after the word padding. The
-- | branches hang in the order given, measured by the function the caller
-- | passes, each in the role the caller gives it (its own under a
-- | baseline, the phrase's under a phrase's horizontal, P2-T03 ruling 3),
-- | the first under the start of the words and each next one
-- | `attachmentSpacing` further on, or, once a branch that reaches below
-- | and to the side has come, as far on as their extents need
-- | (`placedBranches`). The stretch is long enough for the words and for
-- | every attachment point, with the padding at each end. The slot's
-- | extent is that of its words and branches; its stretch is drawn by
-- | whoever holds the line and occupies nothing here.
module Features.Layout.Slot
  ( MeasureBranch
  , SlotBranches
  , SlotParts
  , slotFragmentWith
  , branchesExtent
  , movedSlot
  , slotText
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Foldable (foldl)
import Data.FoldableWithIndex (foldlWithIndex)
import Data.Maybe (fromMaybe, maybe)
import Data.String (joinWith)
import Data.TraversableWithIndex (traverseWithIndex)
import Data.Tuple (Tuple(..), fst)
import Domain.Diagram (Branch, Role, Slot)
import Domain.Extent (Extent, extentOf, fit, merge, noExtent)
import Domain.Fragment
  ( Anchors
  , Fragment
  , lower
  , movedWith
  , overlayAll
  , shift
  )
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , boxOf
  , fromInt
  , negateUnits
  )
import Domain.Primitive (Primitive(..), rightward)
import Features.Layout.Failure (LayoutFailure, measured)
import Features.Layout.Hanging (hasDependents)
import Features.Layout.Slant (attachmentSpacing)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm, sizeOf)
import Features.Layout.TextBox (TextSize, levelTextBox, levelTextPolygon)

-- | How a branch is measured, attached at the point given, given its
-- | place among the slot's branches.
type MeasureBranch = Point → Int → Branch → Either LayoutFailure Fragment

-- | How the slot's branches are measured, and the role each is drawn in,
-- | which sets how far apart plain slants attach.
type SlotBranches = { measure ∷ MeasureBranch, roleOf ∷ Branch → Role }

-- | The slot, and its words and its branches alone, each where it is
-- | drawn.
type SlotParts =
  { fragment ∷ Fragment, words ∷ Fragment, branches ∷ Array Fragment }

-- | The branches placed so far: where each attaches, each moved there,
-- | their merged extent, and whether any reaches below and aside.
type Placed =
  { positions ∷ Array Units
  , fragments ∷ Array Fragment
  , extent ∷ Extent
  , nested ∷ Boolean
  }

-- | The slot with its line at height `line`, or the first failure, in
-- | tree order, to lay out its words or a branch.
slotFragmentWith
  ∷ SlotBranches → Style → Units → Slot → Either LayoutFailure SlotParts
slotFragmentWith branches style line slot = ado
  size ← measured (sizeOf style text)
  hung ← traverseWithIndex (branches.measure (onLine line (fromInt 0)))
    slot.branches
  in slotOf style line text (placed hung) size
  where
  text = slotText slot
  placed hung = placedBranches style branches.roleOf (paired hung)
  paired hung = Array.zip slot.branches hung

-- | The merged extent of the slot's branches alone.
branchesExtent ∷ SlotParts → Extent
branchesExtent parts = foldl merge noExtent (map _.extent parts.branches)

-- | The slot moved by the offset, its words and branches lowered with
-- | their extents built anew where their shapes then stand (P2-T03 ruling
-- | 5), and its extent theirs merged: nothing in it is measured again.
movedSlot ∷ Style → Offset → SlotParts → SlotParts
movedSlot style (Offset offset) parts =
  { fragment: movedWith (Offset offset) extent parts.fragment
  , words
  , branches
  }
  where
  height = (settingsOf style).bandHeight
  moved fragment = shift offset.x (lower height offset.y fragment)
  words = moved parts.words
  branches = map moved parts.branches
  extent = foldl merge words.extent (map _.extent branches)

-- | The words of a slot as one text.
slotText ∷ Slot → String
slotText slot = joinWith " " (NonEmptyArray.toArray slot.words)

-- | The stretch, the words on it and the branches placed along it.
slotOf ∷ Style → Units → String → Placed → TextSize → SlotParts
slotOf style line text placed size =
  { fragment: overlayAll anchors
      (NonEmptyArray.cons' stretch (Array.cons words placed.fragments))
  , words
  , branches: placed.fragments
  }
  where
  origin = onLine line (fromInt 0)
  end = onLine line (stretchLength style size.advance placed.positions)
  anchors =
    { left: origin
    , right: end
    , attachments: map (onLine line) placed.positions
    , marked: markedEnds style line size.advance placed.positions
    }
  stretch =
    { bounds: boxOf origin end
    , anchors
    , primitives: []
    , shapes: []
    , extent: noExtent
    , junctions: []
    }
  words = wordsFragment style line anchors size text

-- | The words on the line, their baseline the text gap above its centre,
-- | after the padding.
wordsFragment ∷ Style → Units → Anchors → TextSize → String → Fragment
wordsFragment style line anchors size text =
  { bounds: levelTextBox size start
  , anchors
  , primitives: [ LabelPrimitive label ]
  , shapes: [ polygon ]
  , extent: extentOf settings.bandHeight polygon
  , junctions: []
  }
  where
  polygon = levelTextPolygon size start
  settings = settingsOf style
  start = Point
    { x: settings.wordPadding, y: line <> negateUnits settings.textGap }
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
markedEnds
  ∷ Style → Units → Units → Array Units → { first ∷ Point, last ∷ Point }
markedEnds style line advance positions =
  { first: onLine line (foldl min wordsStart positions)
  , last: onLine line (foldl max (wordsStart <> advance) positions)
  }
  where
  wordsStart = (settingsOf style).wordPadding

-- | Where each branch attaches along the slot, and the branch moved
-- | there (P2-T02 ruling 5, P2-T03 ruling 5). The first attaches at the
-- | padding. While no branch so far reaches below and aside, each next
-- | one attaches `attachmentSpacing` after the one before, as in Phase 1.
-- | From the first slant with dependents or the first phrase on, each
-- | attaches at the larger of that and Kennedy's fit of its whole extent
-- | after the merged extent of the branches before it, an em / 16 apart,
-- | the hair text keeps from a stroke (T04b ruling 1). A slot with none
-- | of them merges and fits no extent at all (review round 3, F3). The
-- | spacing is that of the role each branch is drawn in.
placedBranches
  ∷ Style → (Branch → Role) → Array (Tuple Branch Fragment) → Placed
placedBranches style roleOf branches =
  foldlWithIndex (placeNext style roleOf slotNested) nothingPlaced branches
  where
  slotNested = Array.any (hasDependents <<< fst) branches
  nothingPlaced =
    { positions: [], fragments: [], extent: noExtent, nested: false }

-- | The next branch placed; its extent merged only in a slot where some
-- | branch reaches below and aside, which alone fits extents.
placeNext
  ∷ Style
  → (Branch → Role)
  → Boolean
  → Int
  → Placed
  → Tuple Branch Fragment
  → Placed
placeNext style roleOf slotNested index placed (Tuple branch fragment) =
  { positions: Array.snoc placed.positions position
  , fragments: Array.snoc placed.fragments moved
  , extent: mergedExtent
  , nested
  }
  where
  nested = placed.nested || hasDependents branch
  position = positionOf style index placed nested (roleOf branch) fragment
  moved = shift position fragment
  mergedExtent
    | slotNested = merge placed.extent moved.extent
    | otherwise = placed.extent

-- | Where the branch, drawn in the role given, attaches: the padding for
-- | the first, otherwise the spacing after the one before, and once a
-- | branch that reaches below and aside has come no earlier than its fit,
-- | which only then is computed.
positionOf
  ∷ Style → Int → Placed → Boolean → Role → Fragment → Units
positionOf style index placed nested role fragment =
  if index == 0 then settings.wordPadding else afterPrevious
  where
  afterPrevious = if nested then fittedAfter spaced else spaced
  settings = settingsOf style
  previous = fromMaybe (fromInt 0) (Array.last placed.positions)
  spaced = previous <> attachmentSpacing style role
  fittedAfter least = maybe least (max least)
    (fit (sixteenthOfEm settings) placed.extent fragment.extent)

onLine ∷ Units → Units → Point
onLine line x = Point { x, y: line }
