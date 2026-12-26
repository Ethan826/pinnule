-- | The box a label's text occupies (T03 ruling 4). A horizontal label's
-- | box is its advance by its ascent and descent, from the baseline start.
-- | A slanted label's box is that rectangle rotated along its slant,
-- | with exact corners rounded outward to whole units,
-- | then grown for the error of the angle the SVG writer prints. The same
-- | rectangles, exact and unrounded, are the polygons whose extents layout
-- | fits (R3).
module Features.Layout.TextBox
  ( TextSize
  , levelTextBox
  , slantedTextBox
  , slantedTextBoxWith
  , angleAllowance
  , levelTextPolygon
  , slantedTextPolygon
  , slantedTextPolygonWith
  , slantedDescenderPolygon
  , uprightTextBox
  , uprightBoundsBox
  , uprightTextPolygon
  , boxPolygon
  , inCornerParts
  , pointInParts
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Domain.Extent (CornerPoint)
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
import Domain.Slope (Slope, cornerScale, dimensions, modifierSlant)
import Domain.Primitive (Direction, directionY)
import Domain.TextMetrics (DescenderBox)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | A label's advance along its baseline, and its font's rise above and
-- | fall below it.
type TextSize = { advance ∷ Units, ascent ∷ Units, descent ∷ Units }

-- | A rotated corner with denominator equal to the slope's length.
type RotationNumerators = { x ∷ Units, y ∷ Units }

-- | sin(0.005°) = 0.0000872664… < 873 / 10,000,000: the most a point at
-- | distance d along a label moves when the printed angle is off by the
-- | 0.005 degrees of rounding to two decimals is d × 873 / 10,000,000.
angleErrorNumerator ∷ Int
angleErrorNumerator = 873

angleErrorDenominator ∷ Int
angleErrorDenominator = 10000000

levelTextBox ∷ TextSize → Point → Box
levelTextBox size (Point start) = boxOf
  (Point { x: start.x, y: start.y <> negateUnits size.ascent })
  (Point { x: start.x <> size.advance, y: start.y <> size.descent })

-- | The four corners of the rotated rectangle as fractions, rounded outward,
-- | grown by `angleAllowance` on every side.
slantedTextBox ∷ TextSize → Point → Box
slantedTextBox = slantedTextBoxWith modifierSlant

slantedTextBoxWith ∷ Slope → TextSize → Point → Box
slantedTextBoxWith slope size start = grow (angleAllowance size)
  (boxOf (Point least) (Point greatest))
  where
  corners = slantedCorners slope size start
  length = (dimensions slope).length
  least =
    { x: divideRoundingDown (lowest _.x) length
    , y: divideRoundingDown (lowest _.y) length
    }
  greatest =
    { x: divideRoundingUp (highest _.x) length
    , y: divideRoundingUp (highest _.y) length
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

-- | A vertical label's ascent goes to the right when it reads down and
-- | to the left when it reads up. Its advance follows the baseline.
uprightTextBox ∷ Direction → TextSize → Point → Box
uprightTextBox direction size (Point start) = boxOf
  (Point { x: start.x <> times (negate sign) size.descent, y: start.y })
  (Point { x: start.x <> times sign size.ascent, y: start.y <> along })
  where
  sign = directionY direction
  along = times sign size.advance

-- | That box grown by the allowance the bounds of any label that does not
-- | read rightward are held to (T03 ruling 4).
uprightBoundsBox ∷ Direction → TextSize → Point → Box
uprightBoundsBox direction size start = grow (angleAllowance size)
  (uprightTextBox direction size start)

-- | A vertical label's exact box as a polygon in corner parts, around it in
-- | order.
uprightTextPolygon ∷ Direction → TextSize → Point → Array CornerPoint
uprightTextPolygon direction size start =
  boxPolygon (uprightTextBox direction size start)

-- | A horizontal label's box as a polygon in corner parts, around it in order.
levelTextPolygon ∷ TextSize → Point → Array CornerPoint
levelTextPolygon size start = boxPolygon (levelTextBox size start)

-- | A box's corners in corner parts, around it in order.
boxPolygon ∷ Box → Array CornerPoint
boxPolygon box =
  [ corner least.x least.y
  , corner greatest.x least.y
  , corner greatest.x greatest.y
  , corner least.x greatest.y
  ]
  where
  Point least = minCorner box
  Point greatest = maxCorner box
  corner x y = inCornerParts (Point { x, y })

-- | A slanted label's exact box, before rounding and allowance, as a
-- | polygon in corner parts, around it in order.
slantedTextPolygon ∷ TextSize → Point → Array CornerPoint
slantedTextPolygon = slantedTextPolygonWith cornerScale modifierSlant

slantedTextPolygonWith ∷ Int → Slope → TextSize → Point → Array CornerPoint
slantedTextPolygonWith scale slope size start = map (toParts scale slope)
  (NonEmptyArray.toArray (slantedCorners slope size start))

-- | A descender box of a slanted label, its glyph's ink from `left` to
-- | `right` along the baseline and `depth` below it, as a polygon in
-- | corner parts, around it in order (P3-T02c, R7).
slantedDescenderPolygon ∷ Point → DescenderBox → Array CornerPoint
slantedDescenderPolygon start box = map toCorner
  [ { along: box.left, across: fromInt 0 }
  , { along: box.right, across: fromInt 0 }
  , { along: box.right, across: box.depth }
  , { along: box.left, across: box.depth }
  ]
  where
  toCorner = toParts cornerScale modifierSlant
    <<< rotationNumerators modifierSlant start

-- | A whole point in the corner scale used by layout.
inCornerParts ∷ Point → CornerPoint
inCornerParts = pointInParts cornerScale

pointInParts ∷ Int → Point → CornerPoint
pointInParts scale (Point point) =
  { x: scaled scale point.x, y: scaled scale point.y }

-- | The rotation uses the slope and its normal as columns, divided by
-- | their common length. Positive across points toward the descent.
slantedCorners ∷ Slope → TextSize → Point → NonEmptyArray RotationNumerators
slantedCorners slope size start = rotationNumerators slope start
  <$> NonEmptyArray.cons'
    { along: fromInt 0, across: negateUnits size.ascent }
    [ { along: size.advance, across: negateUnits size.ascent }
    , { along: size.advance, across: size.descent }
    , { along: fromInt 0, across: size.descent }
    ]

rotationNumerators
  ∷ Slope → Point → { along ∷ Units, across ∷ Units } → RotationNumerators
rotationNumerators slope (Point start) { along, across } =
  { x: times length start.x <> times run along
      <> times (negate fall) across
  , y: times length start.y <> times fall along
      <> times run across
  }

  where
  { run, fall, length } = dimensions slope

toParts ∷ Int → Slope → RotationNumerators → CornerPoint
toParts scale slope point =
  { x: scaled factor point.x, y: scaled factor point.y }
  where
  factor = scale / (dimensions slope).length

scaled ∷ Int → Units → BigInt
scaled factor length = BigInt.fromInt factor * toBigInt length
