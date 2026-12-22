-- | A fork's joiner labels and its correlative (P2-T04 ruling 4): each
-- | gap's conjunction, or "(and)" for an understood one, written reading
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
-- |   the first and last gaps keep it clear of the arms (G2e1 R5, R6);
-- | - otherwise the apex stands as near the joiner as lets every box, and
-- |   the stroke of the correlative's line, lie a hair beyond each arm's
-- |   stroke, measured at right angles to the arm's line, and each arm
-- |   meet its line no further in than the joiner (`apexBound`).
module Features.Layout.ForkLabels
  ( Spacing
  , Label
  , PlacedLabel
  , Link
  , Box
  , roomFor
  , closingRoom
  , gapLabel
  , correlativeLabel
  , linkOf
  , labelBox
  , linkBox
  , apexBound
  , armRun
  ) where

import Prelude

import Domain.Slope (forkDimensions)

import Data.Foldable (foldl)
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

-- | Twice a step's fall, 8: the arm constraints are taken in eighths so
-- | that half a width and run / fall of a height can be compared exactly.
apexScale ∷ Int
apexScale = 2 * forkDimensions.fall

-- | How deep a gap must be for a label of the advance given between its
-- | lines: the advance, a hair and half a line above and below it.
roomFor ∷ Spacing → Units → Units
roomFor spacing advance =
  advance <> times 2 (spacing.hair <> spacing.halfLine)

-- | G2e1 ruling 6. Twice the depth at which the arm clears the
-- | label's far edge, plus the advance centered in that gap.
closingRoom ∷ Spacing → Label → Units
closingRoom spacing label = max ordinary (label.size.advance <> times 2 depth)
  where
  ordinary = roomFor spacing label.size.advance
  far = spacing.halfJoiner <> spacing.hair <> widthOf label.size
  margin = times (2 * forkDimensions.length) spacing.hair
    <> times forkDimensions.length spacing.lineWidth
  depth = divideRoundingUp (times apexScale far <> margin)
    (2 * forkDimensions.run)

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

-- | The apex's x on the joiner's side, its lines `up` above and `down`
-- | below it: the nearest the joiner at which each arm meets its line no
-- | further in than the joiner, and every box given, each label's and
-- | the correlative's line's, lies a hair beyond both arms' strokes. For a
-- | box with a near edge e (its left when the apex is to the left) and
-- | top t and bottom b, its heights from the apex, the upper arm's line
-- | along a fork arm through the apex must clear the hair plus half the
-- | stroke width at the label's nearest corner.
apexBound ∷ Spacing → Boolean → Units → Units → Units → Array Box → Units
apexBound spacing opening joiner up down boxes =
  foldl nearer start (boxes >>= boxBounds spacing opening)
  where
  run = armRun (max up down)
  before = joiner <> negateUnits run
  after = joiner <> run
  start = if opening then before else after
  nearer bound next = if opening then min bound next else max bound next

-- | How far across an arm runs for a drop: 3 for each 4 down.
armRun ∷ Units → Units
armRun drop = times forkDimensions.run
  (divideRoundingDown drop forkDimensions.fall)

-- | The two bounds a box sets the apex.
boxBounds ∷ Spacing → Boolean → Box → Array Units
boxBounds spacing opening box =
  if opening then leftBounds else rightBounds
  where
  Point least = box.least
  Point greatest = box.greatest
  heights = [ least.y, negateUnits greatest.y ]
  margin = times (2 * forkDimensions.length) spacing.hair
    <> times forkDimensions.length spacing.lineWidth
  leftBounds = map (leftBound margin least.x) heights
  rightBounds = map (rightBound margin greatest.x) heights

-- | 8 x ≤ 8 e + 6 h - margin: the apex left of a box whose left edge is
-- | e, at a height h from the apex, signed toward the arm.
leftBound ∷ Units → Units → Units → Units
leftBound margin edge height = divideRoundingDown
  ( times apexScale edge <> times (2 * forkDimensions.run) height <> negateUnits
      margin
  )
  apexScale

-- | 8 x ≥ 8 e - 6 h + margin: the apex right of a box whose right edge is
-- | e.
rightBound ∷ Units → Units → Units → Units
rightBound margin edge height = divideRoundingUp
  (times apexScale edge <> margin <> negateUnits rise)
  apexScale
  where
  rise = times (2 * forkDimensions.run) height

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
