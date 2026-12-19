-- | Exact fractions with a positive denominator.
module Domain.Optimization.Rational
  ( Rational
  , whole
  , ratio
  , quotient
  , floorOf
  ) where

import Prelude

import Data.Maybe (Maybe(..))
import Data.Ord (abs)
import JS.BigInt (BigInt)

newtype Rational = Rational { numerator ∷ BigInt, denominator ∷ BigInt }

derive newtype instance Eq Rational

instance Ord Rational where
  compare (Rational left) (Rational right) =
    compare (left.numerator * right.denominator)
      (right.numerator * left.denominator)

instance Semiring Rational where
  zero = whole zero
  one = whole one
  add (Rational left) (Rational right) = reduced
    (left.numerator * right.denominator + right.numerator * left.denominator)
    (left.denominator * right.denominator)
  mul (Rational left) (Rational right) = reduced
    (left.numerator * right.numerator)
    (left.denominator * right.denominator)

instance Ring Rational where
  sub left (Rational right) = left + Rational
    (right { numerator = negate right.numerator })

instance Show Rational where
  show (Rational value) =
    show value.numerator <> "/" <> show value.denominator

whole ∷ BigInt → Rational
whole numerator = Rational { numerator, denominator: one }

ratio ∷ BigInt → BigInt → Maybe Rational
ratio numerator denominator
  | denominator == zero = Nothing
  | denominator < zero = Just (negativeRatio numerator denominator)
  | otherwise = Just (reduced numerator denominator)

-- | Division is defined only for a nonzero divisor.
quotient ∷ Rational → Rational → Maybe Rational
quotient (Rational left) (Rational right) =
  ratio (left.numerator * right.denominator)
    (left.denominator * right.numerator)

floorOf ∷ Rational → BigInt
floorOf (Rational value) = value.numerator / value.denominator

-- | Reduce a fraction whose denominator is positive.
reduced ∷ BigInt → BigInt → Rational
reduced numerator denominator
  | numerator == zero = whole zero
  | denominator == one = whole numerator
  | otherwise = normalized numerator denominator

normalized ∷ BigInt → BigInt → Rational
normalized numerator denominator = Rational
  { numerator: numerator / common, denominator: denominator / common }
  where
  common = gcd (abs numerator) denominator

negativeRatio ∷ BigInt → BigInt → Rational
negativeRatio numerator denominator = reduced (negate numerator)
  (negate denominator)
