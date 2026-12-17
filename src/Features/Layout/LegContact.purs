-- | Where a relative possessive's level leg meets its slant (P3-T02c
-- | ruling 4, owner rulings R4, R7 and R8). R4 puts the contact at the
-- | slant's middle: the whole point of its lattice, a whole number of
-- | steps along the slant from its top, nearest half its steps, the upper where
-- | two are as near.
-- |
-- | The leg comes from the left, so near the slant it runs through the
-- | band below the baseline of the slant's own word, which reaches past
-- | the slant wherever the font's descent exceeds the text gap. R7 lets
-- | it, wherever no glyph of the word has ink there by the per-glyph
-- | descender data (`descenders.json`), keeping the em / 16 a level
-- | line's descenders keep from its slants (P2-T04d), measured as
-- | `Features.Layout.Descenders` measures it. The clearance oracle checks
-- | the same rule (`Test.DrawingChecks`).
-- |
-- | Where the leg from the middle would come nearer a glyph's ink than
-- | that, the contact is the lattice point nearest the middle, between
-- | the slant's top and its foot, from which it would not, the upper
-- | where two are as near; where none is clear, the slant's foot, past
-- | the word's end, which always clears (owner ruling R8). So the drawing
-- | never holds an obstructed contact.
-- | The leg is checked as reaching left past every glyph's ink, so the
-- | drawn leg, which ends at its port, is checked at its whole length.
-- | These are the design's rules adapted, with no published source of
-- | their own.
module Features.Layout.LegContact (legContactOf) where

import Prelude

import Domain.Slope (modifierDimensions, cornerPartsPerUnit)

import Data.Array as Array
import Data.Either (either)
import Data.Foldable (minimum)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.Tuple (Tuple(..))
import Domain.Diagram (Role(..))
import Domain.Extent (CornerPoint)
import Domain.Fragment (Fragment)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , displace
  , divideRoundingDown
  , fromBigInt
  , fromInt
  , negateUnits
  , times
  , toBigInt
  )
import Domain.Primitive (Label, Primitive(..), Segment, slantDirection)
import Features.Layout.Descenders (forbiddenShifts)
import Features.Layout.StrokePolygon (levelPolygon)
import Features.Layout.Style
  ( Style
  , descendersOf
  , settingsOf
  , sixteenthOfEm
  , strokeFor
  )
import Features.Layout.TextBox (slantedDescenderPolygon)
import JS.BigInt as BigInt

-- | Where the leg meets the slant, which leaves the branch given at its
-- | top: its middle, the lattice point nearest it whose leg clears the
-- | ink of the branch's slanted words, or its foot (R8).
legContactOf ∷ Style → Fragment → Segment → Point
legContactOf style branch slant =
  contactOn (legClears style (inkOf style branch)) slant

-- | The slant's middle if its leg clears, otherwise the nearest point
-- | whose leg does, or the foot. Only a middle that does not clear asks
-- | for the others.
contactOn ∷ (Point → Boolean) → Segment → Point
contactOn clears slant =
  if clears middle then middle
  else nearestClear clears slant
  where
  middle = middleOf slant

-- | The first point between the slant's ends, nearest its middle first,
-- | whose leg clears, or the slant's foot when none does (R8).
nearestClear ∷ (Point → Boolean) → Segment → Point
nearestClear clears slant =
  fromMaybe slant.to (Array.find clears (nearestFirst slant))

-- | The whole point of the slant's lattice nearest its middle, the upper
-- | where two are as near (R4).
middleOf ∷ Segment → Point
middleOf slant = stepsDown slant (stepsOf slant `div` 2)

-- | The slant's lattice points between its top and its foot, neither
-- | included, nearest its middle first, the upper of two as near first.
nearestFirst ∷ Segment → Array Point
nearestFirst slant = map (stepsDown slant)
  (Array.sortWith (nearness steps) everyStep)
  where
  steps = stepsOf slant
  everyStep = Array.mapWithIndex stepAfter (Array.replicate (steps - 1) unit)
  stepAfter index _ = index + 1

-- | How far the step lies from the middle, in half steps, and then the
-- | step itself, so that the upper of two as near comes first.
nearness ∷ Int → Int → Tuple Int Int
nearness steps step = Tuple (abs (2 * step - steps)) step
  where
  abs value = if value < 0 then negate value else value

-- | The whole steps along the slant the slant takes.
stepsOf ∷ Segment → Int
stepsOf slant = fromMaybe 0
  (BigInt.toInt (toBigInt (divideRoundingDown run modifierDimensions.run)))
  where
  Point from = slant.from
  Point to = slant.to
  run = to.x <> negateUnits from.x

-- | The point the given whole steps along the slant down from the slant's top.
stepsDown ∷ Segment → Int → Point
stepsDown slant step = displace slant.from
  ( Offset
      { x: times modifierDimensions.run count
      , y: times modifierDimensions.fall count
      }
  )
  where
  count = fromInt step

-- | The descender boxes of the branch's slanted words, as polygons in
-- | corner parts.
inkOf ∷ Style → Fragment → Array (Array CornerPoint)
inkOf style branch =
  Array.concatMap glyphsOf (Array.mapMaybe slantedLabel branch.primitives)
  where
  glyphsOf label = either (const [])
    (map (slantedDescenderPolygon label.start))
    (descendersOf style label.text)

slantedLabel ∷ Primitive → Maybe Label
slantedLabel primitive = case primitive of
  LabelPrimitive label | label.direction == slantDirection →
    Just label
  _ → Nothing

-- | Whether a level leg reaching left from the contact past every box
-- | keeps the margin from each.
legClears ∷ Style → Array (Array CornerPoint) → Point → Boolean
legClears style inks contact = Array.all apart inks
  where
  margin = sixteenthOfEm (settingsOf style)
  leg = levelPolygon
    { from: leftOf margin inks contact
    , to: contact
    , stroke: strokeFor style Connector
    }
  apart box = maybe true (not <<< holdsNoMove) (forbiddenShifts margin leg box)
  holdsNoMove forbidden = forbidden.after < mempty && mempty < forbidden.before

-- | A point on the contact's level left of every box by more than the
-- | margin, and at least a unit left of the contact. A box's least x in
-- | corner parts, converted back to units, is at most a unit off its floor,
-- | which the
-- | further unit covers.
leftOf ∷ Units → Array (Array CornerPoint) → Point → Point
leftOf margin inks (Point contact) = Point
  { x: min (contact.x <> negateUnits unit) beyondInk, y: contact.y }
  where
  unit = fromInt 1
  leastCorner = minimum (map _.x (Array.concat inks))
  beyondInk = maybe contact.x pastBox leastCorner
  pastBox corner = fromBigInt (corner / cornerPartsPerUnit)
    <> negateUnits (margin <> fromInt 2)
