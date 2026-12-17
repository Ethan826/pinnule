-- | Where a slot's appositive stands on its line (notation reference 2.17,
-- | P2-T05 ruling 4 and session ruling R1): after the noun's words, as an
-- | opening label "( words" and a closing parenthesis ")", its branches
-- | hanging under its own words from its first word on, as a slot's hang
-- | under its words (`Features.Layout.SlotGroup`), and always between its
-- | parentheses.
-- |
-- | The opening label is measured as a group whose first word starts at
-- | the padding, so its first branch attaches under that word. The
-- | closing parenthesis stands a word space, the font's own space
-- | advance, after the words, or the word padding after the last
-- | attachment, whichever is farther, and then at the least whole
-- | distance on at which no slant of the appositive comes within an em /
-- | 16 of its descenders (`Features.Layout.LineDescenders`, P2-T04d).
-- |
-- | Descender clearance is settled here, before the fit, and the fit then
-- | moves the label and its branches together, so the first attachment
-- | stands as far into the label as it would with no noun's branch to
-- | clear. Under a first word too short to hold a slant clear of its own
-- | descender, "( g", that is past the word (review round 2, F2).
-- |
-- | The two are then moved along the line as one piece by the least
-- | distance at which: the opening label starts a word space after the
-- | noun's words; it starts no earlier than the noun's last attachment,
-- | so that neither group's branches hang under the other's words; the
-- | branches of each lie an em / 16 after everything of the other in every
-- | band both occupy, Kennedy's fit ("Drawing Trees", 1996), as a slot's
-- | branches are fitted (`Features.Layout.Attachments`), each side's
-- | shapes out of the other's rays and their shelves apart
-- | (`Domain.Reserve`, P3-T02a ruling 3), the labels of the
-- | two kept apart by the word space alone; and no slant of either comes
-- | within an em / 16 of a descender of the other's words, parentheses
-- | included. The rules that the appositive moves right, never the
-- | noun's branches, and that the closing parenthesis follows the last
-- | attachment have no published source: they are the owner's rulings of
-- | 2026-12-04, after Reed and Kellogg's drawings, where the noun keeps
-- | its place and the appositive's modifiers hang between its
-- | parentheses.
module Features.Layout.SlotAppositive
  ( Appositive
  , placedAppositive
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Foldable (foldl)
import Data.Maybe (maybe)
import Domain.Diagram (SlotAppositive)
import Domain.Diagram.Appositive (closingLabel, openingLabel)
import Domain.Extent (Extent)
import Domain.Fragment (Fragment, overlayAll)
import Domain.Geometry (Point(..), Units, fromInt, negateUnits)
import Domain.Reserve (Reserving, fitClear, sideOf)
import Features.Layout.Failure (LayoutFailure, measured)
import Features.Layout.LineDescenders (Part, clearAcross)
import Features.Layout.SlotGroup
  ( Group
  , SlotBranches
  , branchesOnly
  , groupEnd
  , groupFragment
  , groupOf
  , labelGroup
  , movedGroup
  )
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm, sizeOf)

-- | An appositive placed: its opening label with its branches, and its
-- | closing parenthesis.
type Appositive = { opening ∷ Group, closing ∷ Group }

-- | What the opening label writes before the appositive's first word.
opening ∷ String
opening = "( "

-- | The word space between the noun's words and the opening label, and
-- | between the appositive's words and its closing parenthesis.
space ∷ String
space = " "

-- | The appositive, its branches counted after the noun's `before`,
-- | placed after the noun's group on the line at height `line`; or the
-- | first failure to measure it.
placedAppositive
  ∷ SlotBranches
  → Style
  → Units
  → { noun ∷ Group, before ∷ Int }
  → SlotAppositive
  → Either LayoutFailure Appositive
placedAppositive branches style line slot appositive = do
  prefix ← measured (sizeOf style opening)
  gap ← measured (sizeOf style space)
  local ← groupOf branches style line
    { text: openingLabel appositive.words
    , start: padding <> negateUnits prefix.advance
    , branches: appositive.branches
    , before: slot.before
    }
  closed ← closedAfter style line local gap.advance
  distance ← distanceAfter style line slot.noun closed gap.advance
  pure (movedAppositive distance closed)
  where
  padding = (settingsOf style).wordPadding

-- | The opening group and its closing parenthesis, which stands at the
-- | farther of a word space after the words and the padding after the
-- | last attachment, moved on until clear of the group's slants.
closedAfter
  ∷ Style → Units → Group → Units → Either LayoutFailure Appositive
closedAfter style line local gap = do
  size ← measured (sizeOf style closingLabel)
  start ← clearAcross style local.lineRole line
    (partOf (groupFragment style line local))
    ( partOf
        ( groupFragment style line
            (labelGroup local.lineRole closingLabel size zero)
        )
    )
    (closingFloor style local gap)
  pure
    { opening: local
    , closing: labelGroup local.lineRole closingLabel size start
    }
  where
  zero = fromInt 0

-- | Where the closing parenthesis may start at the least: a word space
-- | after the words, and the padding after the last attachment.
closingFloor ∷ Style → Group → Units → Units
closingFloor style local gap = maybe afterWords (max afterWords <<< padded)
  (Array.last local.placed.positions)
  where
  afterWords = groupEnd local <> gap
  padded position = position <> (settingsOf style).wordPadding

-- | The least distance to move the appositive at or above its floor at
-- | which its branches and the noun's each fit after everything of the
-- | other an em / 16 apart, and the slants of each clear the descenders
-- | of the other's words.
distanceAfter
  ∷ Style → Units → Group → Appositive → Units → Either LayoutFailure Units
distanceAfter style line noun appositive gap =
  clearAcross style noun.lineRole line (partOf nounFragment) (partOf whole)
    fitted
  where
  margin = sixteenthOfEm (settingsOf style)
  nounFragment = groupFragment style line noun
  whole = appositiveFragment style line appositive
  fitted = foldl max (floorOf noun appositive.opening gap)
    ( Array.catMaybes
        [ fitClear margin (branchesSide noun) whole
        , fitClear margin nounFragment (branchesSide appositive.opening)
        ]
    )

-- | The group's branches alone as one side of a fit: their extent, and
-- | what each draws and reserves (`Domain.Reserve`, P3-T02a ruling 3).
branchesSide ∷ Group → Record (Reserving (extent ∷ Extent))
branchesSide group = sideOf (branchesOnly group) group.placed.fragments

-- | The least distance: a word space after the noun's words, and no
-- | earlier than the noun's last attachment.
floorOf ∷ Group → Group → Units → Units
floorOf noun local gap = max afterWords afterBranches
  <> negateUnits local.start
  where
  afterWords = groupEnd noun <> gap
  afterBranches = maybe afterWords identity
    (Array.last noun.placed.positions)

-- | The appositive's labels and branches drawn where they stand.
appositiveFragment ∷ Style → Units → Appositive → Fragment
appositiveFragment style line appositive = overlayAll anchors
  ( NonEmptyArray.cons' (groupFragment style line appositive.opening)
      [ groupFragment style line appositive.closing ]
  )
  where
  at = Point { x: appositive.opening.start, y: line }
  anchors =
    { left: at, right: at, attachments: [], marked: { first: at, last: at } }

movedAppositive ∷ Units → Appositive → Appositive
movedAppositive distance appositive =
  { opening: movedGroup distance appositive.opening
  , closing: movedGroup distance appositive.closing
  }

-- | A part of the line with no gaps.
partOf ∷ Fragment → Part
partOf fragment = { fragment, gaps: [] }
