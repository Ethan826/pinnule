-- | The box a label's text occupies (T03 ruling 4). A horizontal label's
-- | box is its advance by its ascent and descent, from the baseline start.
-- | A slanted label reads along (3, 4); its box is that rectangle rotated,
-- | with corners computed exactly in fifths of a unit and rounded outward,
-- | then grown for the error of the angle the SVG writer prints. The same
-- | rectangles, exact and unrounded, are the polygons whose extents layout
-- | fits (R3).
module Features.Layout.TextBox
  ( TextSize
  , slopeRun
  , slopeFall
  , slopeLength
  , levelTextBox
  , slantedTextBox
  , angleAllowance
  , levelTextPolygon
  , slantedTextPolygon
  , slantedDescenderPolygon
  , uprightTextBox
  , uprightBoundsBox
  , uprightTextPolygon
  , boxPolygon
  , inTenths
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Domain.Extent (TenthPoint)
import Domain.Geometry
  ( Box
  , Point(..)
  , Units
  , boxOf
  , divideRoundingDown
  , divideRoundingUp
  , fromInt
  , grow
  , maxCorner
  , minCorner
  , negateUnits
  , times
  , toBigInt
  )
import Domain.Primitive (directionX, directionY, threeFour)
import Domain.TextMetrics (DescenderBox)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | A label's advance along its baseline, and its font's rise above and
-- | fall below it.
type TextSize = { advance ∷ Units, ascent ∷ Units, descent ∷ Units }

-- | A point in fifths of a unit.
type Fifths = { x ∷ Units, y ∷ Units }

-- | The slope of a slant, (3, 4), and its length, 5 (T03 ruling 1).
slopeRun ∷ Int
slopeRun = directionX threeFour

slopeFall ∷ Int
slopeFall = directionY threeFour

slopeLength ∷ Int
slopeLength = 5

-- | sin(0.005°) = 0.0000872664… < 873 / 10,000,000: the most a point at
-- | distance d along a label moves when the printed angle is off by the
-- | 0.005 degrees of rounding to two decimals is d × 873 / 10,000,000.
angleErrorNumerator ∷ Int
angleErrorNumerator = 873

angleErrorDenominator ∷ Int
angleErrorDenominator = 10000000

tenthsPerUnit ∷ Int
tenthsPerUnit = 10

-- | Fifths make tenths when doubled.
tenthsPerFifth ∷ Int
tenthsPerFifth = 2

levelTextBox ∷ TextSize → Point → Box
levelTextBox size (Point start) = boxOf
  (Point { x: start.x, y: start.y <> negateUnits size.ascent })
  (Point { x: start.x <> size.advance, y: start.y <> size.descent })

-- | The four corners of the rotated rectangle in fifths, rounded outward,
-- | grown by `angleAllowance` on every side.
slantedTextBox ∷ TextSize → Point → Box
slantedTextBox size start = grow (angleAllowance size)
  (boxOf (Point least) (Point greatest))
  where
  corners = slantedCorners size start
  least =
    { x: divideRoundingDown (lowest _.x) slopeLength
    , y: divideRoundingDown (lowest _.y) slopeLength
    }
  greatest =
    { x: divideRoundingUp (highest _.x) slopeLength
    , y: divideRoundingUp (highest _.y) slopeLength
    }
  lowest coordinate = NonEmptyArray.foldl1 min (coordinate <$> corners)
  highest coordinate = NonEmptyArray.foldl1 max (coordinate <$> corners)

-- | ceil(d × 873 / 10,000,000) + 1 units (ruling 4), where d bounds the
-- | distance of every corner from the label's start, about which the SVG
-- | writer rotates: the advance plus the greater of the ascent and the
-- | descent, since each corner lies at most the advance along and one of
-- | them across (T03 round 3, F3).
angleAllowance ∷ TextSize → Units
angleAllowance size = fromInt 1 <> divideRoundingUp
  (times angleErrorNumerator farthest)
  angleErrorDenominator
  where
  farthest = size.advance <> max size.ascent size.descent

-- | The box of a label reading down the page from its start, (0, 1): its
-- | ascent to the right of the start and its descent to the left, its
-- | advance downward (P2-T04 ruling 4).
uprightTextBox ∷ TextSize → Point → Box
uprightTextBox size (Point start) = boxOf
  (Point { x: start.x <> negateUnits size.descent, y: start.y })
  (Point { x: start.x <> size.ascent, y: start.y <> size.advance })

-- | That box grown by the allowance the bounds of any label that does not
-- | read rightward are held to (T03 ruling 4).
uprightBoundsBox ∷ TextSize → Point → Box
uprightBoundsBox size start = grow (angleAllowance size)
  (uprightTextBox size start)

-- | A downward label's exact box as a polygon in tenths, around it in
-- | order.
uprightTextPolygon ∷ TextSize → Point → Array TenthPoint
uprightTextPolygon size start = boxPolygon (uprightTextBox size start)

-- | A horizontal label's box as a polygon in tenths, around it in order.
levelTextPolygon ∷ TextSize → Point → Array TenthPoint
levelTextPolygon size start = boxPolygon (levelTextBox size start)

-- | A box's corners in tenths, around it in order.
boxPolygon ∷ Box → Array TenthPoint
boxPolygon box =
  [ corner least.x least.y
  , corner greatest.x least.y
  , corner greatest.x greatest.y
  , corner least.x greatest.y
  ]
  where
  Point least = minCorner box
  Point greatest = maxCorner box
  corner x y = inTenths (Point { x, y })

-- | A slanted label's exact box, before rounding and allowance, as a
-- | polygon in tenths, around it in order.
slantedTextPolygon ∷ TextSize → Point → Array TenthPoint
slantedTextPolygon size start = map fifthsInTenths
  (NonEmptyArray.toArray (slantedCorners size start))

-- | A descender box of a slanted label, its glyph's ink from `left` to
-- | `right` along the baseline and `depth` below it, as a polygon in
-- | tenths, around it in order (P3-T02c, R7).
slantedDescenderPolygon ∷ Point → DescenderBox → Array TenthPoint
slantedDescenderPolygon start box = map (fifthsInTenths <<< cornerAt)
  [ { along: box.left, across: fromInt 0 }
  , { along: box.right, across: fromInt 0 }
  , { along: box.right, across: box.depth }
  , { along: box.left, across: box.depth }
  ]
  where
  cornerAt = cornerInFifths start

-- | A point in tenths of a unit.
inTenths ∷ Point → TenthPoint
inTenths (Point point) =
  { x: scaled tenthsPerUnit point.x, y: scaled tenthsPerUnit point.y }

-- | The corners of a slanted label in fifths, around it in order:
-- | 5 × start + along × (3, 4) + across × (-4, 3), where positive across
-- | is the side the descent falls to.
slantedCorners ∷ TextSize → Point → NonEmptyArray Fifths
slantedCorners size start = cornerInFifths start <$> NonEmptyArray.cons'
  { along: fromInt 0, across: negateUnits size.ascent }
  [ { along: size.advance, across: negateUnits size.ascent }
  , { along: size.advance, across: size.descent }
  , { along: fromInt 0, across: size.descent }
  ]

cornerInFifths ∷ Point → { along ∷ Units, across ∷ Units } → Fifths
cornerInFifths (Point start) { along, across } =
  { x: times slopeLength start.x <> times slopeRun along
      <> times (negate slopeFall) across
  , y: times slopeLength start.y <> times slopeFall along
      <> times slopeRun across
  }

fifthsInTenths ∷ Fifths → TenthPoint
fifthsInTenths point =
  { x: scaled tenthsPerFifth point.x, y: scaled tenthsPerFifth point.y }

scaled ∷ Int → Units → BigInt
scaled factor length = BigInt.fromInt factor * toBigInt length
