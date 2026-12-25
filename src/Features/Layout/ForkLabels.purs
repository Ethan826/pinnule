-- | A fork's joiner labels and its correlative (P2-T04 ruling 4): each
-- | gap's conjunction written reading
-- | down the page, (0, 1), in its gap between the joiner and the apex;
-- | the correlative written the same way on the apex side of the first
-- | gap's conjunction, joined to it by a short dashed line at right
-- | angles to the joiner (HL p. 39, *Key* p. 92). Every distance is a
-- | margin layout already keeps (P2-T04 ruling 5):
-- |
-- | - a label's box lies an em / 16, the hair text keeps from a stroke
-- |   (T04b ruling 1), beyond the joiner's stroke, and beyond each line's
-- |   stroke above and below it, centered in its gap; so a gap is at least
-- |   the label's advance, two hairs and a line's width deep (`roomFor`);
-- | - the correlative's box lies the dashed line, half an em long (owner
-- |   ruling R2 (b)), and a hair at each end of it, beyond the
-- |   conjunction's box;
-- | - for a closing fork without a correlative, the box is the ink and
-- |   the first and last gaps keep it clear of the light arms, sliding
-- |   labels inward in a fork of three or more (G3b rulings 4–7);
-- | - otherwise the apex stands as near the joiner as lets every box, and
-- |   the stroke of the correlative's line, lie a hair beyond each arm's
-- |   stroke, measured at right angles to the arm's line, and each arm
-- |   meet its line no further in than the joiner (`Features.Layout.ForkApex`).
module Features.Layout.ForkLabels
  ( Spacing
  , Label
  , PlacedLabel
  , Link
  , Box
  , roomFor
  , closingRoom
  , closingRoomAt
  , ArmClearance(..)
  , armDepth
  , gapLabel
  , correlativeLabel
  , linkOf
  , labelBox
  , linkBox
  , armMargin
  ) where

import Prelude

import Domain.Geometry
  ( Point(..)
  , Units
  , divideRoundingDown
  , divideRoundingUp
  , maxCorner
  , minCorner
  , negateUnits
  , times
  )
import Domain.Slope (Slope, dimensions)
import Features.Layout.TextBox
  ( TextSize
  , uprightTextBox
  )

-- | The margins a fork keeps: the hair, half the width of its lines and of
-- | its joiner, a full line width, and the length of a correlative's line.
type Spacing =
  { hair ∷ Units
  , halfLine ∷ Units
  , halfJoiner ∷ Units
  , lineWidth ∷ Units
  , link ∷ Units
  }

-- | A label's text and size.
type Label = { text ∷ String, size ∷ TextSize }

-- | A label and where its baseline starts.
type PlacedLabel = { text ∷ String, size ∷ TextSize, start ∷ Point }

-- | A correlative's dashed line, level, from one x to another.
type Link = { y ∷ Units, from ∷ Units, to ∷ Units }

-- | A box by its least and greatest corners.
type Box = { least ∷ Point, greatest ∷ Point }

-- | The number of corners adjacent to a gap.
data ArmClearance = BetweenArms | BesideArm | BetweenLines

-- | How deep a gap must be for a label of the advance given between its
-- | lines: the advance, a hair and half a line above and below it.
roomFor ∷ Spacing → Units → Units
roomFor spacing advance =
  advance <> times 2 (spacing.hair <> spacing.halfLine)

-- | G2e1 ruling 6. Twice the depth at which the arm clears the
-- | label's far edge, plus the advance centered in that gap.
closingRoom ∷ Slope → Spacing → Label → Units
closingRoom = closingRoomAt BetweenArms

-- | G3b ruling 4: one line margin for each side that has no arm.
closingRoomAt ∷ ArmClearance → Slope → Spacing → Label → Units
closingRoomAt clearance slope spacing label = max ordinary armed
  where
  advance = label.size.advance
  ordinary = roomFor spacing advance
  depth = armDepth slope spacing label
  lineMargin = spacing.hair <> spacing.halfLine
  armed = case clearance of
    BetweenArms → betweenArms
    BesideArm → besideArm
    BetweenLines → ordinary
  betweenArms = advance <> times 2 depth
  besideArm = advance <> depth <> lineMargin

-- | The distance from a corner that clears the far edge of the label.
-- | The full normal-clearance inequality is rounded once (G3b ruling 4).
armDepth ∷ Slope → Spacing → Label → Units
armDepth slope spacing label =
  divideRoundingUp (times (2 * fall) far <> armMargin slope spacing)
    (2 * run)
  where
  far = spacing.halfJoiner <> spacing.hair <> widthOf label.size
  { fall, run } = dimensions slope

-- | Twice the perpendicular clearance from the arm's center, scaled by
-- | its length. The clearance includes half the stroke width and a hair.
armMargin ∷ Slope → Spacing → Units
armMargin slope spacing =
  times length (times 2 spacing.hair <> spacing.lineWidth)
  where
  length = (dimensions slope).length

-- | The gap's label, centered between the lines at the heights given,
-- | beside the joiner at x on the apex's side, which `opening` says is
-- | the left.
gapLabel
  ∷ Spacing → Boolean → Units → Units → Units → Label → PlacedLabel
gapLabel spacing opening joiner above below label =
  placedAt label (sideOf spacing opening joiner label.size)
    (centeredBetween spacing above below label.size.advance)

-- | The correlative beside the first gap's label, on the apex's side.
correlativeLabel
  ∷ Spacing → Boolean → PlacedLabel → Units → Units → Label → PlacedLabel
correlativeLabel spacing opening beside above below label =
  placedAt label (if opening then leftStart else rightStart) down
  where
  box = labelBox beside
  apart = times 2 spacing.hair <> spacing.link
  down = centeredBetween spacing above below label.size.advance
  leftBox = xOf box.least <> negateUnits (apart <> widthOf label.size)
  leftStart = leftBox <> label.size.descent
  rightStart = xOf box.greatest <> apart <> label.size.descent

-- | The dashed line from the correlative's box to the conjunction's, a
-- | hair from each, halfway down where both boxes stand.
linkOf ∷ Spacing → PlacedLabel → PlacedLabel → Link
linkOf spacing correlative conjunction =
  { y: top <> divideRoundingDown (bottom <> negateUnits top) 2
  , from: xOf left.greatest <> spacing.hair
  , to: xOf right.least <> negateUnits spacing.hair
  }
  where
  first = labelBox correlative
  second = labelBox conjunction
  leftFirst = xOf first.least < xOf second.least
  left = if leftFirst then first else second
  right = if leftFirst then second else first
  top = max (yOf first.least) (yOf second.least)
  bottom = min (yOf first.greatest) (yOf second.greatest)

-- | The exact box of a label reading down the page, by its corners.
labelBox ∷ PlacedLabel → Box
labelBox label = { least: minCorner box, greatest: maxCorner box }
  where
  box = uprightTextBox label.size label.start

-- | The box a correlative's dashed line's stroke fills, its ends cut
-- | square: half the joiner's width above and below it (P2-T04 review
-- | round 2, F2).
linkBox ∷ Spacing → Link → Box
linkBox spacing link =
  { least: Point { x: link.from, y: top }
  , greatest: Point { x: link.to, y: bottom }
  }
  where
  top = link.y <> negateUnits spacing.halfJoiner
  bottom = link.y <> spacing.halfJoiner

-- | Where the label's start goes across: its box a hair beyond the
-- | joiner's stroke, on the apex's side.
sideOf ∷ Spacing → Boolean → Units → TextSize → Units
sideOf spacing opening joiner size =
  if opening then before else after
  where
  apart = spacing.halfJoiner <> spacing.hair
  before = joiner <> negateUnits (apart <> size.ascent)
  after = joiner <> apart <> size.descent

-- | Where a label of the advance starts down its gap: centered, a hair and
-- | half a line inside each line.
centeredBetween ∷ Spacing → Units → Units → Units → Units
centeredBetween spacing above below advance =
  inside <> divideRoundingDown slack 2
  where
  margin = spacing.halfLine <> spacing.hair
  inside = above <> margin
  slack = below <> negateUnits (inside <> advance <> margin)

placedAt ∷ Label → Units → Units → PlacedLabel
placedAt label x y =
  { text: label.text, size: label.size, start: Point { x, y } }

-- | A label's box across: its ascent and its descent.
widthOf ∷ TextSize → Units
widthOf size = size.ascent <> size.descent

xOf ∷ Point → Units
xOf (Point point) = point.x

yOf ∷ Point → Units
yOf (Point point) = point.y
