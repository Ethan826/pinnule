-- | Each conjunction sits between the joiner and the apex and reads
-- | along the joiner. The correlative sits on the apex side of
-- | the first gap's conjunction. A short dashed line at right angles to
-- | the joiner connects them (HL p. 39, *Key* p. 92).
-- |
-- | - a label's box lies a hair (an em / 16) beyond the joiner's stroke
-- |   and the strokes of the lines above and below it. A gap is at least
-- |   the label's advance, two hairs and a line's width deep (`roomFor`);
-- | - the correlative's box sits beyond the conjunction's box with room
-- |   for a half-em dashed line and a hair at each end;
-- | - in a printed frame without a correlative, the label's box
-- |   follows its ink. The first and last gaps keep it clear of the light
-- |   arms. On a fork of three or more lines, the labels may slide inward;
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
  , armedRoom
  , armedRoomAt
  , ArmClearance(..)
  , armDepth
  , gapLabel
  , directedGapLabel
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
import Domain.Primitive (Direction, directionY, downward)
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
type PlacedLabel =
  { text ∷ String, size ∷ TextSize, start ∷ Point, direction ∷ Direction }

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

-- | Twice the depth at which the arm clears the
-- | label's far edge, plus the advance centered in that gap.
armedRoom ∷ Slope → Spacing → Label → Units
armedRoom = armedRoomAt BetweenArms

-- | Leave room for the label to clear the line on each side of the gap
-- | and any arms that border it.
armedRoomAt ∷ ArmClearance → Slope → Spacing → Label → Units
armedRoomAt clearance slope spacing label = max ordinary armed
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
-- | Round up once after computing the full perpendicular clearance.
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
gapLabel = directedGapLabel downward

-- | Center the label's box in the gap, with its reading direction
-- | determining which corner of the box contains the baseline start.
directedGapLabel
  ∷ Direction → Spacing → Boolean → Units → Units → Units → Label → PlacedLabel
directedGapLabel direction spacing opening joiner above below label =
  placedAt direction label
    (sideOf direction spacing opening joiner label.size)
    (if directionY direction < 0 then top <> label.size.advance else top)
  where
  top = centeredBetween spacing above below label.size.advance

-- | The correlative beside the first gap's label, on the apex's side.
correlativeLabel
  ∷ Spacing → Boolean → PlacedLabel → Units → Units → Label → PlacedLabel
correlativeLabel spacing opening beside above below label =
  placedAt downward label (if opening then leftStart else rightStart) down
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

-- | The exact box of a vertical label, by its corners.
labelBox ∷ PlacedLabel → Box
labelBox label = { least: minCorner box, greatest: maxCorner box }
  where
  box = uprightTextBox label.direction label.size label.start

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
sideOf ∷ Direction → Spacing → Boolean → Units → TextSize → Units
sideOf direction spacing opening joiner size =
  if opening then before else after
  where
  apart = spacing.halfJoiner <> spacing.hair
  rises = directionY direction < 0
  right = if rises then size.descent else size.ascent
  left = if rises then size.ascent else size.descent
  before = joiner <> negateUnits (apart <> right)
  after = joiner <> apart <> left

-- | Where a label of the advance starts down its gap: centered, a hair and
-- | half a line inside each line.
centeredBetween ∷ Spacing → Units → Units → Units → Units
centeredBetween spacing above below advance =
  inside <> divideRoundingDown slack 2
  where
  margin = spacing.halfLine <> spacing.hair
  inside = above <> margin
  slack = below <> negateUnits (inside <> advance <> margin)

placedAt ∷ Direction → Label → Units → Units → PlacedLabel
placedAt direction label x y =
  { text: label.text, size: label.size, start: Point { x, y }, direction }

-- | A label's box across: its ascent and its descent.
widthOf ∷ TextSize → Units
widthOf size = size.ascent <> size.descent

xOf ∷ Point → Units
xOf (Point point) = point.x

yOf ∷ Point → Units
yOf (Point point) = point.y
