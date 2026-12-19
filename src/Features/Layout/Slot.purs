-- | Measure a slot at its line's height. Words and branches are initially
-- | arranged with word padding (T03 ruling 6), in order, with appositives
-- | placed by SlotAppositive. On clause and conjunct lines SlotCenter
-- | aligns plain groups with their words (G2d rulings 2 and 5, R15).
-- | Line places that arrangement between its dividers. Phrase objects
-- | keep their own G2c centering through ObjectCenter.
module Features.Layout.Slot
  ( module Exports
  , slotFragmentWith
  , centeredSlotFragmentWith
  , branchesExtent
  , movedSlot
  , slotText
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Foldable (foldl)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.String (joinWith)
import Data.TraversableWithIndex (traverseWithIndex)
import Domain.Diagram (Apposition(..), Role, Slot, SlotAppositive)
import Domain.Extent (Extent, merge, noExtent)
import Domain.Fragment
  ( Anchors
  , Fragment
  , lower
  , movedWith
  , overlayAll
  , shift
  , unconnected
  )
import Domain.Geometry (Offset(..), Point(..), Units, boxOf, fromInt)
import Features.Layout.Attachments (Placed, placedBranches)
import Features.Layout.Failure (LayoutFailure, measured)
import Features.Layout.Reserved (overlayClear)
import Features.Layout.SlotAppositive (Appositive, placedAppositive)
import Features.Layout.SlotClauses (connectedSlot)
import Features.Layout.SlotRaised (raisedFor)
import Features.Layout.SlotCenter (centerGroup)
import Features.Layout.SlotParts (SlotParts)
import Features.Layout.SlotParts (SlotParts) as Exports
import Features.Layout.SlotGroup
  ( Group
  , SlotBranches
  , clearanceOf
  , groupEnd
  , groupOf
  , labelFragment
  , wordsFragment
  )
import Features.Layout.SlotGroup (MeasureBranch, SlotBranches) as Exports
import Features.Layout.Style (Style, descendersOf, settingsOf, sizeOf)
import Features.Layout.TextBox (TextSize)

-- | What a refusal names when the stretch, words and branches of a slot
-- | are drawn together (`overlayClear`) and a shape of one meets a ray
-- | of another (P3-T02a ruling 3; review 2, N2): the branches were
-- | placed by `fitClear`, but the words by their descenders alone.
slotWords ∷ String
slotWords = "a slot's words and branches"

-- | The slot with its line at height `line`, or the first failure, in
-- | tree order, to lay out its words or a branch.
slotFragmentWith
  ∷ SlotBranches → Style → Units → Slot → Either LayoutFailure SlotParts
slotFragmentWith = slotFragmentUsing (const pure)

-- | A slot on a line solved by G2d. The group is aligned before
-- | connecting the slot, so the anchor and port follow its content.
centeredSlotFragmentWith
  ∷ SlotBranches → Style → Units → Slot → Either LayoutFailure SlotParts
centeredSlotFragmentWith branches style line = slotFragmentUsing
  (centerGroup style branches.lineRole line)
  branches
  style
  line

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

slotFragmentUsing
  ∷ (Slot → SlotParts → Either LayoutFailure SlotParts)
  → SlotBranches
  → Style
  → Units
  → Slot
  → Either LayoutFailure SlotParts
slotFragmentUsing align branches style line slot = measuredSlot
  >>= align slot
  >>= raisedFor style line slot.port
  >>= connectedSlot branches.clause style line slot
  where
  measuredSlot = case slot.appositive of
    Just (SimpleApposition appositive) →
      appositiveSlot appositive branches style line slot
    _ → plainSlot branches style line slot

-- | A slot with no appositive: its words and the branches placed under
-- | them.
plainSlot
  ∷ SlotBranches → Style → Units → Slot → Either LayoutFailure SlotParts
plainSlot branches style line slot = do
  size ← measured (sizeOf style text)
  boxes ← measured (descendersOf style text)
  hung ← traverseWithIndex (branches.measure (onLine line (fromInt 0)))
    slot.branches
  plainOf style branches.lineRole line text (placed boxes hung) size
  where
  text = slotText slot
  padding = (settingsOf style).wordPadding
  placed boxes hung = placedBranches style branches.roleOf
    (clearanceOf style branches.lineRole line padding boxes)
    (Array.zip slot.branches hung)

-- | The stretch, the words on it and the branches placed along it; refused
-- | by name if the words meet a branch's ray (`slotWords`).
plainOf
  ∷ Style
  → Role
  → Units
  → String
  → Placed
  → TextSize
  → Either LayoutFailure SlotParts
plainOf style role line text placed size = ado
  fragment ← overlayClear style slotWords anchors
    ( NonEmptyArray.cons' (stretchOf anchors)
        (Array.cons words placed.fragments)
    )
  in { fragment, words, branches: placed.fragments }
  where
  padding = (settingsOf style).wordPadding
  end = max (padding <> size.advance <> padding)
    (fromMaybe padding (Array.last placed.positions) <> padding)
  anchors =
    { left: onLine line (fromInt 0)
    , right: onLine line end
    , attachments: map (onLine line) placed.positions
    , marked:
        { first: onLine line (foldl min padding placed.positions)
        , last: onLine line
            (foldl max (padding <> size.advance) placed.positions)
        }
    }
  words = labelFragment style role line anchors size text padding

-- | A slot with the appositive given: the noun's group, then the
-- | appositive's opening label and closing parenthesis, placed after it.
appositiveSlot
  ∷ SlotAppositive
  → SlotBranches
  → Style
  → Units
  → Slot
  → Either LayoutFailure SlotParts
appositiveSlot appositive branches style line slot = do
  noun ← groupOf branches style line
    { text: slotText slot
    , start: (settingsOf style).wordPadding
    , branches: slot.branches
    , before: 0
    }
  placed ← placedAppositive branches style line
    { noun, before: Array.length slot.branches }
    appositive
  groupedOf style line noun placed

-- | The stretch, the noun's words and the appositive's labels on it, and
-- | every branch placed along it; refused by name if a label meets a
-- | branch's ray (`slotWords`). The words alone are labels, which carry
-- | no rays, joined plainly.
groupedOf
  ∷ Style → Units → Group → Appositive → Either LayoutFailure SlotParts
groupedOf style line noun appositive = ado
  fragment ← overlayClear style slotWords anchors
    (NonEmptyArray.cons' (stretchOf anchors) (Array.concatMap drawnOf groups))
  in
    { fragment
    , words: overlayAll anchors (NonEmptyArray.cons' (label noun) labels)
    , branches: Array.concatMap _.placed.fragments groups
    }
  where
  groups = [ noun, appositive.opening, appositive.closing ]
  anchors = groupAnchors style line groups
  label = wordsFragment style line anchors
  labels = map label [ appositive.opening, appositive.closing ]
  drawnOf group = Array.cons (label group) group.placed.fragments

-- | The stretch's ends, the attachment points of every group's branches,
-- | and what it marks on its line: the first and last of the words' ends
-- | and the attachment points, without the padding beyond them. The
-- | noun's words come first, so they start first.
groupAnchors ∷ Style → Units → Array Group → Anchors
groupAnchors style line groups =
  { left: onLine line (fromInt 0)
  , right: onLine line
      (foldl max (lastPosition <> padding) (map wordsReach groups))
  , attachments: map (onLine line) positions
  , marked:
      { first: onLine line (foldl min padding positions)
      , last: onLine line (foldl max wordsEnd positions)
      }
  }
  where
  padding = (settingsOf style).wordPadding
  positions = Array.concatMap _.placed.positions groups
  lastPosition = fromMaybe padding (Array.last positions)
  wordsReach group = groupEnd group <> padding
  wordsEnd = foldl max padding (map groupEnd groups)

-- | The stretch between the anchors' ends, which draws and occupies
-- | nothing.
stretchOf ∷ Anchors → Fragment
stretchOf anchors = unconnected
  { bounds: boxOf anchors.left anchors.right
  , anchors
  , primitives: []
  , shapes: []
  , extent: noExtent
  , junctions: []
  , crossings: []
  }

onLine ∷ Units → Units → Point
onLine line x = Point { x, y: line }
