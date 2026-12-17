-- | Exact plane geometry. A length is a whole number of units, one unit
-- | being a thousandth of an SVG user unit, so sums never round and the
-- | laws below hold with exact equality. The y axis points down, as in SVG.
module Domain.Geometry
  ( Units
  , Point(..)
  , Offset(..)
  , Box
  , fromInt
  , fromBigInt
  , toBigInt
  , negateUnits
  , halfRoundedUp
  , times
  , divideRoundingUp
  , divideRoundingDown
  , displace
  , offsetBetween
  , boxOf
  , grow
  , minCorner
  , maxCorner
  , boxWidth
  , boxHeight
  ) where

import Prelude

import JS.BigInt (BigInt, shr)
import JS.BigInt as BigInt

-- | A length: a whole number of thousandths of an SVG user unit. It holds a
-- | `BigInt` because an `Int` wraps and a `Number` rounds, and a bound on
-- | each length does not bound their sum. Units add and negate; they have
-- | no `Semiring`, since a length times a length is not a length.
newtype Units = Units BigInt

derive newtype instance Eq Units
derive newtype instance Ord Units

instance Show Units where
  show (Units count) = "(Units " <> BigInt.toString count <> ")"

instance Semigroup Units where
  append (Units a) (Units b) = Units (a + b)

instance Monoid Units where
  mempty = Units zero

-- | A place in the plane. Two places do not add, so a point has no
-- | `Semigroup`; `displace` and `offsetBetween` relate it to offsets.
newtype Point = Point { x ∷ Units, y ∷ Units }

derive newtype instance Eq Point

instance Show Point where
  show (Point point) = "(Point " <> show point.x <> " " <> show point.y
    <> ")"

-- | An amount of movement in the plane. Offsets add componentwise.
newtype Offset = Offset { x ∷ Units, y ∷ Units }

derive newtype instance Eq Offset

instance Show Offset where
  show (Offset offset) = "(Offset " <> show offset.x <> " "
    <> show offset.y
    <> ")"

instance Semigroup Offset where
  append (Offset a) (Offset b) = Offset { x: a.x <> b.x, y: a.y <> b.y }

instance Monoid Offset where
  mempty = Offset { x: mempty, y: mempty }

-- | An axis-aligned box, kept as its least and greatest corners so that
-- | equal boxes are equal values. Joining two boxes gives the smallest box
-- | holding both. There is no empty box, so no `Monoid`.
newtype Box = Box { least ∷ Point, greatest ∷ Point }

derive newtype instance Eq Box

instance Show Box where
  show (Box box) = "(boxOf " <> show box.least <> " " <> show box.greatest
    <> ")"

instance Semigroup Box where
  append (Box a) (Box b) = Box
    { least: lesser a.least b.least, greatest: greater a.greatest b.greatest }

fromInt ∷ Int → Units
fromInt count = Units (BigInt.fromInt count)

-- | A whole number of units given as a `BigInt`, for exact arithmetic
-- | done outside this module.
fromBigInt ∷ BigInt → Units
fromBigInt = Units

-- | The whole number of units, for printing.
toBigInt ∷ Units → BigInt
toBigInt (Units count) = count

negateUnits ∷ Units → Units
negateUnits (Units count) = Units (negate count)

-- | Half a length, rounded up to a whole unit: the ceiling of n / 2, which
-- | is the floor of (n + 1) / 2, an arithmetic shift right by one.
halfRoundedUp ∷ Units → Units
halfRoundedUp (Units count) = Units (shr (count + one) one)

-- | A length taken a whole number of times.
times ∷ Int → Units → Units
times count (Units length) = Units (BigInt.fromInt count * length)

-- | The least whole number q with divisor × q at or above the length,
-- | for a positive divisor. A divisor of 0 gives 0, as `div` does.
divideRoundingUp ∷ Units → Int → Units
divideRoundingUp (Units length) divisor = Units
  (negate (negate length / BigInt.fromInt divisor))

-- | The greatest whole number q with divisor × q at or below the length,
-- | for a positive divisor (`div` on `BigInt` is Euclidean, so it rounds
-- | down for a positive divisor). A divisor of 0 gives 0, as `div` does.
divideRoundingDown ∷ Units → Int → Units
divideRoundingDown (Units length) divisor = Units
  (length / BigInt.fromInt divisor)

displace ∷ Point → Offset → Point
displace (Point point) (Offset offset) =
  Point { x: point.x <> offset.x, y: point.y <> offset.y }

-- | The offset that moves the first point onto the second.
offsetBetween ∷ Point → Point → Offset
offsetBetween (Point from) (Point to) =
  Offset { x: difference to.x from.x, y: difference to.y from.y }

-- | The box with two opposite corners, given in either order.
boxOf ∷ Point → Point → Box
boxOf a b = Box { least: lesser a b, greatest: greater a b }

-- | The box moved outward by an amount on every side. A negative amount
-- | moves the sides inward; if they cross, the box is the one their new
-- | positions span.
grow ∷ Units → Box → Box
grow amount (Box box) = boxOf
  (displace box.least (uniform (negateUnits amount)))
  (displace box.greatest (uniform amount))

minCorner ∷ Box → Point
minCorner (Box box) = box.least

maxCorner ∷ Box → Point
maxCorner (Box box) = box.greatest

boxWidth ∷ Box → Units
boxWidth box = offsetX (offsetBetween (minCorner box) (maxCorner box))

boxHeight ∷ Box → Units
boxHeight box = offsetY (offsetBetween (minCorner box) (maxCorner box))

difference ∷ Units → Units → Units
difference a b = a <> negateUnits b

uniform ∷ Units → Offset
uniform amount = Offset { x: amount, y: amount }

offsetX ∷ Offset → Units
offsetX (Offset offset) = offset.x

offsetY ∷ Offset → Units
offsetY (Offset offset) = offset.y

lesser ∷ Point → Point → Point
lesser (Point a) (Point b) = Point { x: min a.x b.x, y: min a.y b.y }

greater ∷ Point → Point → Point
greater (Point a) (Point b) = Point { x: max a.x b.x, y: max a.y b.y }
