-- | Each spacing a fork derives is the least meeting its stated margin
-- | (P2-T04 ruling 5; review round 1, F8), each margin measured directly
-- | from the geometry, never through the function that placed it, and
-- | one unit less, or one lattice step for a line held to the lattice,
-- | failing it:
-- |
-- | - stacking, over generated stacks
-- |   (`Test.Features.LayoutForkStackLeast`);
-- | - a gap's depth (`roomFor`): its label's box a hair inside each
-- |   line's stroke, and not at one unit less;
-- | - the joiner a hair beyond the common edge, a label a hair beyond the
-- |   joiner, and the correlative's dashed line half an em long, a hair
-- |   from each box (owner ruling R2 (b)), each exactly;
-- | - the apex: every label's box a hair beyond each arm's stroke,
-- |   measured at right angles to the arm, and each arm meeting its line
-- |   no further in than the joiner; one unit nearer the joiner breaks
-- |   one.
module Test.Features.LayoutForkSpacing (layoutForkSpacingSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Domain.Diagram (Sides(..))
import Domain.Geometry (Point(..), Units, fromInt, toBigInt)
import Domain.Slope (threeFour)
import Features.Layout.ForkApex (apexBound, armRun)
import Features.Layout.ForkFrame (Span, edgesOf)
import Features.Layout.ForkLabels
  ( Label
  , PlacedLabel
  , Spacing
  , correlativeLabel
  , gapLabel
  , labelBox
  , linkOf
  , roomFor
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.Features.LayoutClosingGaps (closingGapsSpec)
import Test.Features.LayoutClosingRooms (closingRoomsSpec)
import Test.Features.LayoutClosingStack (closingStackSpec)
import Test.Features.LayoutClosingSlope (closingSlopeSpec)
import Test.Features.LayoutForkPending (forkPendingSpec)
import Test.Features.LayoutForkSlopeDraw (forkSlopeDrawSpec)
import Test.Features.LayoutForkSlopeFlow (forkSlopeFlowSpec)
import Test.Features.LayoutForkSlopeLabels (forkSlopeLabelsSpec)
import Test.Features.LayoutForkSlopeStack (forkSlopeStackSpec)
import Test.Features.LayoutForkStackLeast (layoutForkStackLeast)
import Test.Features.LayoutOpeningFork (openingForkSpec)
import Test.Features.LayoutOpeningNests (openingNestsSpec)
import Test.Features.LayoutOpeningAngle (openingAngleSpec)
import Test.Features.LayoutOpeningSlants (openingSlantsSpec)
import Test.Features.LayoutOpeningStack (openingStackSpec)
import Test.Spec (Spec, describe, it)
import Test.Tier.FastSampled (smallGroup)
import Test.Spec.Assertions (shouldEqual)

-- | The reference spacing at 1600: a hair of 100, lines 150 wide, a
-- | dashed joiner 75 wide, a dashed line of half an em.
spacing ∷ Spacing
spacing =
  { hair: fromInt 100
  , halfLine: fromInt 75
  , halfJoiner: fromInt 38
  , lineWidth: fromInt 150
  , link: fromInt 800
  }

layoutForkSpacingSpec ∷ Spec Unit
layoutForkSpacingSpec = describe "Features.Layout, a fork's spacings" do
  smallGroup layoutForkStackLeast
  closingStackSpec
  closingSlopeSpec
  closingRoomsSpec
  closingGapsSpec
  forkSlopeStackSpec
  forkSlopeLabelsSpec
  forkSlopeDrawSpec
  forkSlopeFlowSpec
  openingForkSpec
  openingNestsSpec
  openingAngleSpec
  openingSlantsSpec
  openingStackSpec
  forkPendingSpec
  it "makes a gap just deep enough for its label, and no shallower"
    $ deferred \_ →
        map gapClear [ 0, 1 ] `shouldEqual` [ true, false ]
  it "sets the correlative and kept opening joiners beyond their spans"
    $ deferred \_ →
        joinerMargins unit `shouldEqual` { closing: hair, opening: hair }
  it "sets a label, the dashed line and Both each a hair apart"
    $ deferred \_ →
        besideMargins unit `shouldEqual`
          { label: hair, fromAnd: hair, toBoth: hair, link: BigInt.fromInt 800 }
  it "sets the apex as near the joiner as the arms' margins allow"
    $ deferred \_ →
        map apexLeast [ true, false ]
          `shouldEqual` Array.replicate 2 { at: true, nearer: false }

-- | Whether a label of 2000 lies a hair inside both lines' strokes in a
-- | gap the room `roomFor` gives, less the units given.
gapClear ∷ Int → Boolean
gapClear less = top >= hair && bottom >= hair
  where
  below = roomFor spacing label.size.advance <> fromInt (negate less)
  box = labelBox (gapLabel spacing true (fromInt 0) (fromInt 0) below label)
  top = yOf box.least - units spacing.halfLine
  bottom = units below - units spacing.halfLine - yOf box.greatest
  label = labelOf "and" 2000

-- | How far the joiner's stroke lies beyond the common edge: past the
-- | greatest x on a closing fork, before the least on an opening one.
joinerMargins ∷ Unit → { closing ∷ BigInt, opening ∷ BigInt }
joinerMargins _ = { closing: pastHigh, opening: beforeLow }
  where
  halfJoiner = units spacing.halfJoiner
  pastHigh = units closing.joiner - halfJoiner - units closing.high
  beforeLow = units opening.low - (units opening.joiner + halfJoiner)
  spans = NonEmptyArray.cons' (spanOf 3000 0 3500) [ spanOf 2000 (-200) 2500 ]
  closing = edgesOf spacing Closing { printed: true, correlative: true } spans
  opening = edgesOf spacing Opening { printed: false, correlative: false } spans

-- | How far "and"'s box lies past the joiner's stroke on a closing fork,
-- | the dashed line from "and"'s box and to "Both"'s, and its length.
besideMargins
  ∷ Unit → { label ∷ BigInt, fromAnd ∷ BigInt, toBoth ∷ BigInt, link ∷ BigInt }
besideMargins _ =
  { label: xOf andBox.least - units spacing.halfJoiner
  , fromAnd: units link.from - xOf andBox.greatest
  , toBoth: xOf bothBox.least - units link.to
  , link: units link.to - units link.from
  }
  where
  conjunction = gapLabel spacing false (fromInt 0) (fromInt 0) (fromInt 4000)
    (labelOf "and" 2200)
  correlative = correlativeLabel spacing false conjunction (fromInt 0)
    (fromInt 4000)
    (labelOf "Both" 2900)
  andBox = labelBox conjunction
  bothBox = labelBox correlative
  link = linkOf spacing correlative conjunction

-- | Whether every margin of the apex holds at the x `apexBound` gives,
-- | and at one unit nearer the joiner, for a fork opening or closing
-- | about a joiner at 0, its lines 2000 above and below the apex.
apexLeast ∷ Boolean → { at ∷ Boolean, nearer ∷ Boolean }
apexLeast opening =
  { at: allHold x, nearer: allHold (x + towardApex opening) }
  where
  depth = fromInt 2000
  label = gapLabel spacing opening (fromInt 0) (fromInt (-2000)) depth
    (labelOf "and" 2200)
  labels = [ label ]
  boxes = map labelBox labels
  x = units (apexBound threeFour spacing opening (fromInt 0) depth depth boxes)
  run = units (armRun threeFour depth)
  allHold at = reaches opening run at && Array.all (armsClear opening at)
    labels

-- | Whether the arms, `run` across, meet their lines no further in than
-- | the joiner at 0.
reaches ∷ Boolean → BigInt → BigInt → Boolean
reaches opening run at = towardApex opening * at + run <= zero

-- | 1 when the apex lies left of the joiner, -1 when right: the sign
-- | that makes a distance from the joiner toward the apex negative.
towardApex ∷ Boolean → BigInt
towardApex opening = if opening then one else minusOne

minusOne ∷ BigInt
minusOne = BigInt.fromInt (-1)

-- | Whether the label's box lies a hair beyond both arms' strokes, at
-- | right angles to them: twice the distance along the normal, (4, ±3)
-- | over 5, is at least 10 hairs and 5 widths.
armsClear ∷ Boolean → BigInt → PlacedLabel → Boolean
armsClear opening x label = upper >= least && lower >= least
  where
  box = labelBox label
  nearEdge = if opening then box.least else box.greatest
  across = towardApex opening * (xOf nearEdge - x)
  four = BigInt.fromInt 4
  three = BigInt.fromInt 3
  two = BigInt.fromInt 2
  upper = two * (four * across + three * yOf box.least)
  lower = two * (four * across - three * yOf box.greatest)
  least = BigInt.fromInt 10 * units spacing.hair
    + BigInt.fromInt 5 * units spacing.lineWidth

spanOf ∷ Int → Int → Int → Span
spanOf end low high =
  { end: fromInt end, low: fromInt low, high: fromInt high, gaps: [] }

labelOf ∷ String → Int → Label
labelOf text advance = { text, size }
  where
  size =
    { advance: fromInt advance, ascent: fromInt 1280, descent: fromInt 320 }

hair ∷ BigInt
hair = units spacing.hair

units ∷ Units → BigInt
units = toBigInt

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y
