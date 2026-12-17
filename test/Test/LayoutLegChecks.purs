-- | What the leg tests read from a drawing, from its primitives alone,
-- | apart from layout's code: the level segments off the baseline (legs),
-- | where slants attach to the baseline, a label's own slant, and whether
-- | one label's slant hangs from another's by a leg to the left
-- | (notation reference 2.7).
module Test.LayoutLegChecks
  ( levelLegs
  , attachmentsOf
  , labelNamed
  , ownSlant
  , hangsByLeg
  , onSlotStretch
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum, minimum)
import Data.Maybe (Maybe, fromMaybe)
import Domain.Geometry (Point(..), Units, toBigInt)
import Domain.Primitive (Drawing, Label, Segment, slantDirection)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.LayoutDiagrams (isLevel, isUpright, labelsOf, segmentsOf)

type Vector = { x ∷ BigInt, y ∷ BigInt }

-- | The level segments that are not on the baseline, y = 0.
levelLegs ∷ Drawing → Array Segment
levelLegs drawing = Array.filter isLeg (segmentsOf drawing)
  where
  isLeg segment = isLevel segment && yOf segment.from /= zero

-- | Where each slant meets the baseline, left to right.
attachmentsOf ∷ Drawing → Array BigInt
attachmentsOf drawing = Array.sort
  (map (xOf <<< _.from) (Array.filter attached (segmentsOf drawing)))
  where
  attached segment = alongThreeFour segment && yOf segment.from == zero

-- | The first label with the text.
labelNamed ∷ String → Drawing → Maybe Label
labelNamed text drawing = Array.find named (labelsOf drawing)
  where
  named label = label.text == text

-- | The slant a label along (3, 4) reads along: the one from whose start
-- | the label's start lies a whole number of steps of (3, 4) along it and
-- | ceil(gap / 5) steps of (4, -3) off it.
ownSlant ∷ Units → Drawing → Label → Maybe Segment
ownSlant textGap drawing label = Array.find carries slants
  where
  slants = Array.filter alongThreeFour (segmentsOf drawing)
  offSteps = ceilingFifth (toBigInt textGap)
  carries segment = label.direction == slantDirection
    && isAlong (offsetOf segment.from label.start `minus` off)
  off = { x: four * offSteps, y: negate three * offSteps }

-- | Whether the dependent's slant starts at the left end of a level leg
-- | whose right end lies on the principal's slant, between its ends.
hangsByLeg ∷ Units → Drawing → String → String → Boolean
hangsByLeg textGap drawing dependent principal = fromMaybe false do
  dependentLabel ← labelNamed dependent drawing
  principalLabel ← labelNamed principal drawing
  dependentSlant ← ownSlant textGap drawing dependentLabel
  principalSlant ← ownSlant textGap drawing principalLabel
  pure (Array.any (joins dependentSlant principalSlant) (levelLegs drawing))
  where
  joins dependentSlant principalSlant leg =
    leg.to == dependentSlant.from
      && xOf leg.from > xOf leg.to
      && onSlant principalSlant leg.from

-- | Whether the dependent's slant starts on the baseline, y = 0, within
-- | the stretch of the slot holding the word (owner ruling R1, P2-T04d):
-- | after the last divider or baseline start at or before the word's
-- | start, and before the first divider or baseline end after it. A
-- | divider is an upright stroke crossing the baseline.
onSlotStretch ∷ Units → Drawing → String → String → Boolean
onSlotStretch textGap drawing dependent word = fromMaybe false do
  dependentLabel ← labelNamed dependent drawing
  slant ← ownSlant textGap drawing dependentLabel
  under ← labelNamed word drawing
  lower ← maximum (Array.filter (_ <= xOf under.start) (starts <> dividers))
  upper ← minimum (Array.filter (_ > xOf under.start) (ends <> dividers))
  pure (yOf slant.from == zero && within lower upper (xOf slant.from))
  where
  segments = segmentsOf drawing
  baseline = Array.filter onBaseline segments
  onBaseline segment = isLevel segment && yOf segment.from == zero
  starts = map (xOf <<< _.from) baseline
  ends = map (xOf <<< _.to) baseline
  dividers = map (xOf <<< _.from) (Array.filter crossesLine segments)
  crossesLine segment = isUpright segment
    && yOf segment.from < zero
    && yOf segment.to > zero
  within lower upper x = lower < x && x < upper

-- | Whether a point lies on the slant's center line, strictly between
-- | its ends.
onSlant ∷ Segment → Point → Boolean
onSlant slant point = isAlong start && yOf point < yOf slant.to
  where
  start = offsetOf slant.from point

alongThreeFour ∷ Segment → Boolean
alongThreeFour segment = isAlong (offsetOf segment.from segment.to)

-- | Whether a vector is k (3, 4) for a whole k > 0.
isAlong ∷ Vector → Boolean
isAlong vector = four * vector.x == three * vector.y && vector.x > zero
  && vector.x `mod` three == zero

offsetOf ∷ Point → Point → Vector
offsetOf from to = { x: xOf to - xOf from, y: yOf to - yOf from }

minus ∷ Vector → Vector → Vector
minus a b = { x: a.x - b.x, y: a.y - b.y }

ceilingFifth ∷ BigInt → BigInt
ceilingFifth length = negate (negate length / BigInt.fromInt 5)

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y

three ∷ BigInt
three = BigInt.fromInt 3

four ∷ BigInt
four = BigInt.fromInt 4
