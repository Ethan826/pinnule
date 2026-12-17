-- | Which strokes are a relative possessive's leg onto a slanted label's
-- | own line (P3-T02c, owner ruling R7), found from the drawing's
-- | geometry alone, apart from layout's code: a level dashed stroke
-- | running rightward whose left end is the end of a clause connector, a
-- | dashed stroke along (33, 56), and whose right end lies on the center
-- | line of the label's own line (`Test.OwnLine`), within its ends. A
-- | dashed level stroke joined to no connector is no leg (correction 4,
-- | F3). Such a leg may
-- | enter the label's descender zone, the part of its box below the
-- | baseline, and must clear the body above it; in the zone it keeps an
-- | em / 16 from each glyph's descender box (`Test.DescenderChecks`). A
-- | level label has no such leg, and a leg is checked against every
-- | other label's whole box. All arithmetic is exact, on `BigInt`.
module Test.OwnLeg (ownLegs) where

import Prelude

import Control.Alternative (guard)
import Data.Array as Array
import Data.Maybe (maybe)
import Domain.Geometry (Point(..), toBigInt)
import Domain.Primitive
  ( Label
  , Pattern(..)
  , Segment
  , rightward
  , strokePattern
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.OwnLine (Crossers)

type Vector = { x ∷ BigInt, y ∷ BigInt }

-- | The positions, among the segments, of the legs onto the label's own
-- | line, the one stroke that carries it; none for a level label or one
-- | no single stroke carries.
ownLegs ∷ Label → Crossers → Array Segment → Array Int
ownLegs label crossers segments
  | label.direction == rightward = []
  | otherwise = carriedLegs crossers segments

-- | The positions of the legs onto the one stroke that carries the label,
-- | if one does.
carriedLegs ∷ Crossers → Array Segment → Array Int
carriedLegs crossers segments = maybe [] (legsOnto segments)
  (crossers.carrier >>= Array.index segments)

-- | The positions of the segments that are legs onto the own line.
legsOnto ∷ Array Segment → Segment → Array Int
legsOnto segments own =
  Array.catMaybes (Array.mapWithIndex legAt segments)
  where
  legAt position segment =
    guard (isLegOnto own segment && leavesConnector segments segment)
      $> position

-- | Whether the segment starts where a clause connector among the
-- | segments ends: the joint at a relative possessive's port.
leavesConnector ∷ Array Segment → Segment → Boolean
leavesConnector segments segment = Array.any endsThere segments
  where
  endsThere candidate = isConnector candidate && candidate.to == segment.from

-- | Whether the segment is a dashed stroke along (33, 56), down to the
-- | right or up to the left, as a clause connector is drawn.
isConnector ∷ Segment → Boolean
isConnector segment = strokePattern segment.stroke /= Solid
  && run.x * fall == run.y * runPart
  && run.x * run.y > zero
  where
  run = offsetFrom segment.from segment.to
  runPart = BigInt.fromInt 33
  fall = BigInt.fromInt 56

-- | Whether the segment is a level dashed stroke running rightward to a
-- | point on the own line's center line, between its ends.
isLegOnto ∷ Segment → Segment → Boolean
isLegOnto own segment = dashed && level && onLine && within
  where
  run = offsetFrom segment.from segment.to
  ownRun = offsetFrom own.from own.to
  end = offsetFrom own.from segment.to
  dashed = strokePattern segment.stroke /= Solid
  level = run.y == zero && run.x > zero
  onLine = end.x * ownRun.y - end.y * ownRun.x == zero
  within = dot end ownRun >= zero && dot end ownRun <= dot ownRun ownRun

offsetFrom ∷ Point → Point → Vector
offsetFrom (Point from) (Point to) =
  { x: toBigInt to.x - toBigInt from.x, y: toBigInt to.y - toBigInt from.y }

dot ∷ Vector → Vector → BigInt
dot a b = a.x * b.x + a.y * b.y
