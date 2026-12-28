-- | The gaps of joined modifiers (G4b step 4): how far each conjunction
-- | keeps from the slant on either side of it, and the one width every
-- | gap of the group is given.
-- |
-- | A label keeps, on each side, the greater of two clearances: (a) the
-- | least that keeps its box a hair from that slant's stroke
-- | (`Features.Layout.CoordinationSpacing`), and (b) the least distance
-- | past every interval in which its box would come within a hair of a
-- | shape of the conjunct on that side, word boxes included, or of a
-- | descender box of one of its slanted words, which may reach below the
-- | word's box (`Features.Layout.Descenders`, `forbiddenShifts`;
-- | `Features.Layout.SlantedInk`). Each conjunct is taken as it hangs, lowered
-- | nowhere: lowering moves only what lies further down. A label with no
-- | descender ends at its base, above the dashed line, where only the last
-- | conjunct, hung from the line itself, has anything; so (b) is taken
-- | against the conjuncts before the last only for a label that
-- | descends.
-- |
-- | A gap's room is the greater of its clearances and its label's advance
-- | together, and the least distance between two neighboring slants
-- | (`spacingBetween`). Every gap gets the largest room any of them
-- | needs, since the print spaces a group's slants about equally,
-- | whatever the conjunction (five groups measured, at most 0.35 tall
-- | letters apart).
module Features.Layout.CoordinationGaps
  ( Gap
  , descends
  , gapOf
  , sharedWidth
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum)
import Data.Maybe (Maybe, fromMaybe, maybe)
import Domain.Diagram (Role)
import Domain.Extent (CornerPoint)
import Domain.Fragment (Fragment)
import Domain.Geometry (Offset(..), Point, Units, displace, negateUnits)
import Features.Layout.CoordinationSpacing
  ( Clearances
  , Margins
  , labelBaseline
  , leftClearance
  , rightClearance
  , roomOf
  )
import Features.Layout.Descenders (Forbidden, forbiddenShifts)
import Features.Layout.ForkLabels (Label)
import Features.Layout.SlantedInk (slantedInkOf)
import Features.Layout.SlantSpacing (spacingBetween)
import Features.Layout.Style (Style)
import Features.Layout.TextBox (TextSize, levelTextPolygon)

-- | A gap's label, measured by its ink, and how far it keeps from the
-- | slant on either side.
type Gap = { text ∷ String, size ∷ TextSize, clearances ∷ Clearances }

-- | What a gap's label must clear, beside the slants' strokes: the
-- | conjunct on its left, if it was hung for it, and the one on its right,
-- | if it was.
type Neighbors = { left ∷ Maybe Fragment, right ∷ Maybe Fragment }

-- | Whether a label's box reaches below its base.
descends ∷ Label → Boolean
descends label = label.size.descent > mempty

-- | A label's gap, its clearances the greater of (a) and (b) on each side,
-- | the conjuncts hung at the coordination's attachment given.
gapOf ∷ Style → Margins → Point → Neighbors → Label → Gap
gapOf style margins attachment neighbors label =
  { text: label.text
  , size: label.size
  , clearances:
      { left: atLeast (leftClearance margins label.size.descent)
          (neighbors.left >>= pastOnLeft margins.hair polygon <<< inkOf)
      , right: atLeast (rightClearance margins)
          ( neighbors.right >>=
              pastOnRight margins.hair advance polygon <<< inkOf
          )
      }
  }
  where
  atLeast clearance past = maybe clearance (max clearance) past
  inkOf fragment = fragment.shapes <> slantedInkOf style fragment
  advance = label.size.advance
  polygon = levelTextPolygon label.size
    (displace attachment (Offset { x: mempty, y: labelBaseline margins }))

-- | The width every gap of the group is given: the largest room any of
-- | them needs, and no less than the least distance between two
-- | neighboring slants in the role given.
sharedWidth ∷ Style → Role → Array Gap → Units
sharedWidth style role gaps = max least
  (fromMaybe least (maximum (map room gaps)))
  where
  least = spacingBetween style role role
  room gap = roomOf gap.clearances gap.size.advance

-- | How far right of the left conjunct's slant a label must start to
-- | stand past every interval in which it would come within the hair of
-- | a shape of that conjunct, its start at the slant's attachment when
-- | not moved; nothing if no shape forbids any place. The distance may
-- | be less than nothing.
pastOnLeft
  ∷ Units → Array CornerPoint → Array (Array CornerPoint) → Maybe Units
pastOnLeft hair polygon ink = maximum
  (map _.before (forbiddenBy hair polygon ink))

-- | How far left of the right conjunct's slant a label must end to stand
-- | past every interval in which it would come within the hair of a shape
-- | of that conjunct, its start at the slant's attachment when not
-- | moved; nothing if no shape forbids any place. It may be less than
-- | nothing: a label may end past the attachment of a slant that leans
-- | away from it below the line.
pastOnRight
  ∷ Units
  → Units
  → Array CornerPoint
  → Array (Array CornerPoint)
  → Maybe Units
pastOnRight hair advance polygon ink = maximum
  (map endBefore (forbiddenBy hair polygon ink))
  where
  endBefore interval = negateUnits interval.after <> negateUnits advance

-- | The intervals of places along the line in which the label would come
-- | within the hair of a shape or descender box of the conjunct.
forbiddenBy
  ∷ Units → Array CornerPoint → Array (Array CornerPoint) → Array Forbidden
forbiddenBy hair polygon ink =
  Array.mapMaybe (forbiddenShifts hair polygon) ink
