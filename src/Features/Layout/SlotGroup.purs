-- | One group of words on a slot's line and the branches hanging under
-- | them (T03 ruling 6, P2-T05 ruling 4): a slot's own words, or its
-- | appositive's opening label or closing parenthesis. The words sit on
-- | the line, their baseline the text gap above its center so their
-- | descenders cross it (T04b ruling 1), starting where the group says.
-- | The branches are measured by the function the caller passes, each
-- | given its place among all the slot's branches, and placed along the
-- | line by `Features.Layout.Attachments`, the first at the padding,
-- | clear of the descenders of this group's words.
module Features.Layout.SlotGroup
  ( Group
  , GroupWords
  , MeasureBranch
  , SlotBranches
  , groupOf
  , labelGroup
  , wordsFragment
  , labelFragment
  , clearanceOf
  , groupFragment
  , movedGroup
  , groupEnd
  , branchesOnly
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Maybe (Maybe(..))
import Data.Foldable (foldl)
import Data.TraversableWithIndex (traverseWithIndex)
import Domain.Diagram (Baseline, Branch, Role)
import Domain.Extent (Extent, extentOf, merge, noExtent, shiftExtent)
import Domain.Fragment
  ( Anchors
  , Fragment
  , overlayAll
  , shift
  , unconnected
  )
import Domain.Geometry (Point(..), Units, fromInt, negateUnits)
import Domain.Primitive (Primitive(..), rightward)
import Domain.TextMetrics (DescenderBox)
import Features.Layout.Attachments (Placed, placedBranches)
import Features.Layout.Descenders (Clearance, boxPolygon)
import Features.Layout.Failure (LayoutFailure, measured)
import Features.Layout.Style
  ( Style
  , descendersOf
  , settingsOf
  , sixteenthOfEm
  , sizeOf
  , textGapFor
  )
import Features.Layout.TextBox (TextSize, levelTextBox, levelTextPolygon)

-- | How a branch is measured, attached at the point given, given its
-- | place among the slot's branches.
type MeasureBranch = Point → Int → Branch → Either LayoutFailure Fragment

-- | How the slot's branches are measured, and the role each is drawn in,
-- | which sets how far apart plain slants attach; and how a clause it
-- | holds is measured, as a relative clause's level (P3-T02b).
type SlotBranches =
  { measure ∷ MeasureBranch
  , roleOf ∷ Branch → Role
  , lineRole ∷ Role
  , clause ∷ Baseline → Either LayoutFailure Fragment
  }

-- | What a group is made of: its text, where the text starts, its
-- | branches, and how many of the slot's branches come before them.
type GroupWords =
  { text ∷ String, start ∷ Units, branches ∷ Array Branch, before ∷ Int }

-- | A group measured: its text and its size, where the text starts, and
-- | its branches placed along the line.
type Group =
  { text ∷ String
  , size ∷ TextSize
  , start ∷ Units
  , placed ∷ Placed
  , lineRole ∷ Role
  }

-- | The group with its line at height `line`, or the first failure, in
-- | tree order, to measure its words or a branch.
groupOf
  ∷ SlotBranches
  → Style
  → Units
  → GroupWords
  → Either LayoutFailure Group
groupOf branches style line words = ado
  size ← measured (sizeOf style words.text)
  boxes ← measured (descendersOf style words.text)
  hung ← traverseWithIndex measureAt words.branches
  in
    { text: words.text
    , size
    , start: words.start
    , lineRole: branches.lineRole
    , placed: placedBranches style branches.roleOf
        (clearanceOf style branches.lineRole line words.start boxes)
        (Array.zip words.branches hung)
    }
  where
  measureAt index =
    branches.measure (onLine line (fromInt 0)) (words.before + index)

-- | A label alone, measured, starting at `start`, with no branches: an
-- | appositive's closing parenthesis.
labelGroup ∷ Role → String → TextSize → Units → Group
labelGroup lineRole text size start =
  { text, size, start, lineRole, placed: nothingPlaced }
  where
  nothingPlaced =
    { positions: []
    , fragments: []
    , extent: noExtent
    , nested: false
    , lastRole: Nothing
    }

-- | The group's words on the line, with the anchors given.
wordsFragment ∷ Style → Units → Anchors → Group → Fragment
wordsFragment style line anchors group =
  labelFragment style group.lineRole line anchors group.size group.text
    group.start

-- | The text on the line, starting at `x`, its baseline the text gap
-- | above the line's center, with the anchors given.
labelFragment
  ∷ Style → Role → Units → Anchors → TextSize → String → Units → Fragment
labelFragment style role line anchors size text x = unconnected
  { bounds: levelTextBox size start
  , anchors
  , primitives: [ LabelPrimitive label ]
  , shapes: [ polygon ]
  , extent: extentOf settings.bandHeight polygon
  , junctions: []
  , crossings: []
  }
  where
  polygon = levelTextPolygon size start
  settings = settingsOf style
  start = Point { x, y: line <> negateUnits (textGapFor style role) }
  label =
    { text, start, fontSize: settings.fontSize, direction: rightward }

-- | The group's words and branches drawn where they stand.
groupFragment ∷ Style → Units → Group → Fragment
groupFragment style line group = overlayAll anchors
  (NonEmptyArray.cons' words group.placed.fragments)
  where
  at = onLine line group.start
  anchors =
    { left: at, right: at, attachments: [], marked: { first: at, last: at } }
  words = wordsFragment style line anchors group

-- | The merged extent of the group's branches alone, where they stand.
branchesOnly ∷ Group → Extent
branchesOnly group = foldl merge noExtent
  (map _.extent group.placed.fragments)

-- | The group moved along the line by the distance.
movedGroup ∷ Units → Group → Group
movedGroup distance group = group
  { start = group.start <> distance
  , placed =
      { positions: map (_ <> distance) group.placed.positions
      , fragments: map (shift distance) group.placed.fragments
      , extent: shiftExtent distance group.placed.extent
      , nested: group.placed.nested
      , lastRole: group.placed.lastRole
      }
  }

-- | Where the group's words end.
groupEnd ∷ Group → Units
groupEnd group = group.start <> group.size.advance

-- | What the slants hanging from the line at height `line` must clear:
-- | the descender boxes of words that start at `start`, their baseline
-- | the text gap above the line's center.
clearanceOf ∷ Style → Role → Units → Units → Array DescenderBox → Clearance
clearanceOf style role line start boxes =
  { height: line
  , margin: sixteenthOfEm settings
  , boxes: map (boxPolygon origin) boxes
  }
  where
  settings = settingsOf style
  origin = Point { x: start, y: line <> negateUnits (textGapFor style role) }

onLine ∷ Units → Units → Point
onLine line x = Point { x, y: line }
