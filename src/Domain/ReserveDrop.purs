-- | How far a lower side may drop, straight down in u, below an upper
-- | side (P3-T02a rulings 3 and 5; the design's "Placing the clauses"):
-- | Kennedy's fit on the transposed axis ("Drawing Trees", 1996), as
-- | `fitBelow` is, over sheared columns (`Domain.Shear`), adapted with
-- | the rays (`Domain.Reserve`), compared, never folded into columns. A
-- | ray gives a least or a greatest drop:
-- |
-- | - a downward ray of the upper side: the lower side's shapes in its
-- |   column end above its start; an upward one: they start below it;
-- | - a downward ray of the lower side: the upper side's shapes in its
-- |   column end above its start; an upward one: they start below it;
-- | - two rays one column apart that run the same way meet at every
-- |   drop; a downward one above and an upward one below meet unless the
-- |   lower ends above the upper's start, and the other way round unless
-- |   the lower starts below the upper's end.
-- |
-- | A column here is the ray's reach and the gap each side of it, open:
-- | a shape ending exactly at its edge is clear of it. The
-- | two rays of the connector being placed are exempt from each other:
-- | the caller leaves them out (`Features.Layout.Connector`).
module Domain.ReserveDrop
  ( Range
  , dropRangeWith
  , dropRange
  ) where

import Prelude

import Domain.Slope (SlopeTable, cornerScaleFor, dimensions, slopes)

import Data.Array as Array
import Data.Foldable (foldl, maximum, minimum)
import Data.Maybe (Maybe(..), maybe)
import Domain.Clip (Fraction, roundedDown, roundedUp, xsWithin)
import Domain.Contact (supports)
import Domain.Extent (CornerPoint, columnsOfAtScale, fit, merge, noExtent)
import Domain.Geometry (Units, times, toBigInt)
import Domain.Reserve (Reserving, withinReach)
import Domain.Shelf (besideRay)
import Domain.Shear
  ( Heading(..)
  , Ray
  , Sheared
  , fromShearedParts
  , fromUnitsWith
  , shearedCornerWith
  , toShearedParts
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | The drops allowed: no less than `least`, and no more than `most`.
type Range = { least ∷ Sheared, most ∷ Maybe Sheared }

-- | What one ray asks of a drop.
data Bound = AtLeast Sheared | AtMost Sheared | Blocked

-- | The least and greatest y of a shape in a column, in sheared parts.
type Span = { least ∷ BigInt, greatest ∷ BigInt }

-- | The drops of `lower`, moved straight down in u, at which it clears
-- | `upper` by the gap, in sheared columns of the width given, or
-- | `Nothing` when no drop does.
dropRange
  ∷ ∀ a b
  . { gap ∷ Units, column ∷ Units }
  → Record (Reserving a)
  → Record (Reserving b)
  → Maybe Range
dropRange = dropRangeWith slopes

dropRangeWith
  ∷ ∀ a b
  . SlopeTable
  → { gap ∷ Units, column ∷ Units }
  → Record (Reserving a)
  → Record (Reserving b)
  → Maybe Range
dropRangeWith table spacing upper lower = foldl bounded (Just start) bounds
  where
  scale = BigInt.fromInt (cornerScaleFor table)
  fall = (dimensions table.shared).fall
  sheared = shearedCornerWith table
  margin = fromUnitsWith table spacing.gap
  start =
    { least: maybe mempty (fromShearedParts <<< (_ * scale) <<< toBigInt) fitted
    , most: Nothing
    }
  fitted = columnsFit { scale, fall, sheared } spacing upper lower
  bounds = raysOver sheared margin upper.rays lower.shapes
    <> raysUnder sheared margin lower.rays upper.shapes
    <> rayPairs margin upper.rays lower.rays

-- | What every ray of the upper side asks of the lower side's shapes.
raysOver
  ∷ (CornerPoint → CornerPoint)
  → Sheared
  → Array Ray
  → Array (Array CornerPoint)
  → Array Bound
raysOver sheared margin rays shapes = do
  ray ← rays
  shape ← shapes
  Array.fromFoldable (overBound ray <$> spanInColumn sheared margin ray shape)
  where
  overBound ray span = overHeading ray.heading (startY ray) span

-- | A downward ray above: the shape's bottom at most its start; an
-- | upward one: the shape's top at least its start.
overHeading ∷ Heading → BigInt → Span → Bound
overHeading heading start span = case heading of
  Downward → AtMost (difference start span.greatest)
  Upward → AtLeast (difference start span.least)

-- | A downward ray below: its start at least the shape's bottom; an
-- | upward one: its start at most the shape's top.
underHeading ∷ Heading → BigInt → Span → Bound
underHeading heading start span = case heading of
  Downward → AtLeast (difference span.greatest start)
  Upward → AtMost (difference span.least start)

-- | Two rays in one column, given how far the upper's start lies below
-- | the lower's.
pairHeadings ∷ Heading → Heading → Sheared → Bound
pairHeadings above below apart = case above, below of
  Downward, Upward → AtMost apart
  Upward, Downward → AtLeast apart
  _, _ → Blocked

difference ∷ BigInt → BigInt → Sheared
difference a b = fromShearedParts (a - b)

-- | What every ray of the lower side asks of the upper side's shapes.
raysUnder
  ∷ (CornerPoint → CornerPoint)
  → Sheared
  → Array Ray
  → Array (Array CornerPoint)
  → Array Bound
raysUnder sheared margin rays shapes = do
  ray ← rays
  shape ← shapes
  Array.fromFoldable (underBound ray <$> spanInColumn sheared margin ray shape)
  where
  underBound ray span = underHeading ray.heading (startY ray) span

-- | What every two rays one column apart ask.
rayPairs ∷ Sheared → Array Ray → Array Ray → Array Bound
rayPairs margin upper lower = do
  above ← upper
  below ← lower
  if apart above below then [] else [ pairBound above below ]
  where
  apart above below = distance above below >= reaches above below
  distance above below = abs (columnOf above - columnOf below)
  columnOf ray = toShearedParts ray.start.u
  reaches above below = toShearedParts (above.reach <> below.reach <> margin)
  pairBound above below = pairHeadings above.heading below.heading
    (difference (startY above) (startY below))

-- | The least and greatest y, in whole sheared parts rounded outward, of the
-- | shape within the ray's column, if the shape comes strictly within
-- | the column (`withinReach`, the rule `Domain.Reserve` keeps; review
-- | 3, F5) and is not the stroke the ray starts on (`supports`).
spanInColumn
  ∷ (CornerPoint → CornerPoint) → Sheared → Ray → Array CornerPoint → Maybe Span
spanInColumn sheared margin ray shape
  | supports ray shape = Nothing
  | otherwise = columnSpan margin ray (map sheared shape)

-- | The span in the ray's column of the sheared corners, if their u
-- | comes strictly within it.
columnSpan
  ∷ Sheared → Ray → Array { x ∷ BigInt, y ∷ BigInt } → Maybe Span
columnSpan margin ray sheared = do
  span ← uSpanOf sheared
  if withinReach margin ray span then ySpanOf clipped else Nothing
  where
  width = toShearedParts (besideRay margin ray)
  middle = toShearedParts ray.start.u
  clipped = xsWithin (middle - width) (middle + width) (map turn sheared)
  turn vertex = { x: vertex.y, y: vertex.x }

-- | The least and greatest u of the sheared corners.
uSpanOf ∷ Array { x ∷ BigInt, y ∷ BigInt } → Maybe Span
uSpanOf corners = { least: _, greatest: _ } <$> minimum us <*> maximum us
  where
  us = map _.x corners

-- | The least and greatest of the ys, rounded outward to whole sheared parts.
ySpanOf ∷ Array Fraction → Maybe Span
ySpanOf ys = { least: _, greatest: _ }
  <$> minimum (map (roundedDown one) ys)
  <*> maximum (map (roundedUp one) ys)

-- | Fit in units of 1 / fall. The shear maps a whole point onto
-- | this grid, and each of these units holds `scale` sheared parts.
columnsFit
  ∷ ∀ a b
  . { scale ∷ BigInt, fall ∷ Int, sheared ∷ CornerPoint → CornerPoint }
  → { gap ∷ Units, column ∷ Units }
  → Record (Reserving a)
  → Record (Reserving b)
  → Maybe Units
columnsFit grid spacing upper lower =
  fit (times grid.fall spacing.gap) (columns upper.shapes)
    (columns lower.shapes)
  where
  columns shapes = foldl merge noExtent (map columnOf shapes)
  columnOf shape = columnsOfAtScale grid.scale width (map grid.sheared shape)
  width = times grid.fall spacing.column

-- | A drop range narrowed by one bound.
bounded ∷ Maybe Range → Bound → Maybe Range
bounded found bound = found >>= narrowed
  where
  narrowed range = case bound of
    AtLeast least → Just (raised range least)
    AtMost most → Just (capped range most)
    Blocked → Nothing

-- | The range with its least drop no less than the one given.
raised ∷ Range → Sheared → Range
raised range least = range { least = max range.least least }

-- | The range with its greatest drop no more than the one given.
capped ∷ Range → Sheared → Range
capped range most = range { most = Just (maybe most (min most) range.most) }

startY ∷ Ray → BigInt
startY ray = toShearedParts ray.start.y

abs ∷ BigInt → BigInt
abs value = max value (negate value)
