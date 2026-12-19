-- | Affine coordinates for the reviewed integer program in G2d ruling
-- | 4. Eliminate the centered width from W = s + d + r, keeping its
-- | left and right distances (d, r). The centering pair is equivalent
-- | to 0 <= r - d <= 1. Each fork uses (extra left offset, right
-- | width). Thus every ordered clearance has nonnegative coefficients;
-- | the constant centered span or fork stub is carried separately.
module Domain.Optimization.LineCoordinates
  ( Stretch(..)
  , Location(..)
  , Clearance
  , Affine
  , Coordinates
  , coordinates
  , clearanceRow
  , ownRows
  , objectiveVectors
  , evaluate
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldl)
import Data.Maybe (Maybe(..))
import Data.Tuple (Tuple(..))
import Domain.Optimization.Integer (dot, variable)
import Domain.Optimization.Simplex (LinearRow)
import JS.BigInt (BigInt)

data Stretch
  = Centered { span ∷ BigInt, least ∷ BigInt }
  | Forked { stub ∷ BigInt, right ∷ BigInt, least ∷ BigInt }

data Location = Boundary Int | Content Int

type Clearance = { first ∷ Location, last ∷ Location, bound ∷ BigInt }

type Affine = { coefficients ∷ Array BigInt, constant ∷ BigInt }

type Coordinates =
  { widths ∷ Array Affine
  , offsets ∷ Array Affine
  , boundaries ∷ Array Affine
  , contents ∷ Array Affine
  }

coordinates ∷ Array Stretch → Coordinates
coordinates stretches =
  { widths, offsets, boundaries, contents }
  where
  count = 2 * Array.length stretches
  widths = Array.mapWithIndex (widthOf count) stretches
  offsets = Array.mapWithIndex (offsetOf count) stretches
  boundaries = Array.cons (emptyAffine count)
    (Array.scanl addAffine (emptyAffine count) widths)
  contents = Array.zipWith addAffine boundaries offsets

clearanceRow ∷ Coordinates → Clearance → Maybe LinearRow
clearanceRow positions clearance = do
  first ← locationOf positions clearance.first
  last ← locationOf positions clearance.last
  pure (rowAtLeast (subtractAffine last first) clearance.bound)

ownRows ∷ Array Stretch → Coordinates → Array LinearRow
ownRows stretches positions = Array.concat
  ( Array.zipWith rowsFor stretches
      (Array.zip positions.widths positions.offsets)
  )

objectiveVectors ∷ Array Stretch → Coordinates → Array (Array BigInt)
objectiveVectors stretches positions =
  map _.coefficients (Array.cons total (positions.widths <> forkOffsets))
  where
  total = foldl addAffine (emptyAffine (2 * Array.length stretches))
    positions.widths
  forkOffsets = Array.catMaybes
    (Array.zipWith forkOnly stretches positions.offsets)
  forkOnly stretch offset = case stretch of
    Forked _ → Just offset
    Centered _ → Nothing

evaluate ∷ Array BigInt → Affine → BigInt
evaluate values expression = dot values expression.coefficients +
  expression.constant

widthOf ∷ Int → Int → Stretch → Affine
widthOf count index stretch = case stretch of
  Centered shape → centeredWidth count index shape.span
  Forked fork → forkWidth count index fork.stub

centeredWidth ∷ Int → Int → BigInt → Affine
centeredWidth count index span = combined { constant = span }
  where
  combined = addAffine (coefficient count (2 * index))
    (coefficient count (2 * index + 1))

forkWidth ∷ Int → Int → BigInt → Affine
forkWidth count index stub = combined { constant = stub }
  where
  combined = addAffine (coefficient count (2 * index))
    (coefficient count (2 * index + 1))

offsetOf ∷ Int → Int → Stretch → Affine
offsetOf count index stretch = case stretch of
  Centered _ → atDistance count index
  Forked fork → forkOffset count index fork.stub

atDistance ∷ Int → Int → Affine
atDistance count index = coefficient count (2 * index)

forkOffset ∷ Int → Int → BigInt → Affine
forkOffset count index stub = (coefficient count (2 * index))
  { constant = stub }

emptyAffine ∷ Int → Affine
emptyAffine count = { coefficients: Array.replicate count zero, constant: zero }

coefficient ∷ Int → Int → Affine
coefficient count index =
  { coefficients: variable count index, constant: zero }

addAffine ∷ Affine → Affine → Affine
addAffine left right =
  { coefficients: Array.zipWith (+) left.coefficients right.coefficients
  , constant: left.constant + right.constant
  }

subtractAffine ∷ Affine → Affine → Affine
subtractAffine left right =
  { coefficients: Array.zipWith (-) left.coefficients right.coefficients
  , constant: left.constant - right.constant
  }

rowAtLeast ∷ Affine → BigInt → LinearRow
rowAtLeast expression bound =
  { coefficients: expression.coefficients, bound: bound - expression.constant }

locationOf ∷ Coordinates → Location → Maybe Affine
locationOf positions location = case location of
  Content index → Array.index positions.contents index
  Boundary index → Array.index positions.boundaries index

rowsFor ∷ Stretch → Tuple Affine Affine → Array LinearRow
rowsFor stretch (Tuple width offset) = case stretch of
  Centered shape → centeringRows width offset shape
  Forked fork → forkRows width offset fork

forkRows
  ∷ Affine
  → Affine
  → { stub ∷ BigInt, right ∷ BigInt, least ∷ BigInt }
  → Array LinearRow
forkRows width offset fork =
  [ rowAtLeast width fork.least
  , rowAtLeast (subtractAffine width offset) fork.right
  ]

centeringRows
  ∷ Affine → Affine → { span ∷ BigInt, least ∷ BigInt } → Array LinearRow
centeringRows width offset shape =
  [ rowAtLeast width shape.least
  , rowAtLeast difference shape.span
  , rowAtLeast opposite (negate shape.span - one)
  ]
  where
  twice = addAffine offset offset
  difference = subtractAffine width twice
  opposite = subtractAffine twice width

