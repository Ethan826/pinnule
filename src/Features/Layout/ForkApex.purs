-- | The position of a fork's apex and the run along its arms.
module Features.Layout.ForkApex (apexBound, armRun) where

import Prelude

import Data.Foldable (foldl)
import Domain.Geometry
  ( Point(..)
  , Units
  , divideRoundingDown
  , divideRoundingUp
  , negateUnits
  , times
  )
import Domain.Slope (Slope, dimensions)
import Features.Layout.ForkLabels (Box, Spacing, armMargin)

-- | The apex nearest the joiner that lets both arms reach their lines at
-- | or beyond the joiner and keeps their strokes a hair from every box.
apexBound
  ∷ Slope → Spacing → Boolean → Units → Units → Units → Array Box → Units
apexBound slope spacing opening joiner up down boxes =
  foldl nearer start (boxes >>= boxBounds slope spacing opening)
  where
  run = armRun slope (max up down)
  before = joiner <> negateUnits run
  after = joiner <> run
  start = if opening then before else after
  nearer bound next = if opening then min bound next else max bound next

-- | The run for the drop, counted in whole steps of the arm.
armRun ∷ Slope → Units → Units
armRun slope drop = times run (divideRoundingDown drop fall)
  where
  { run, fall } = dimensions slope

-- | Each arm sets a bound at the box corner nearest its stroke.
boxBounds ∷ Slope → Spacing → Boolean → Box → Array Units
boxBounds slope spacing opening box =
  if opening then leftBounds else rightBounds
  where
  Point least = box.least
  Point greatest = box.greatest
  heights = [ least.y, negateUnits greatest.y ]
  margin = armMargin slope spacing
  leftBounds = map (leftBound slope margin least.x) heights
  rightBounds = map (rightBound slope margin greatest.x) heights

-- | With run R and fall F, an apex left of edge e must satisfy
-- | 2 F × x ≤ 2 F × e + 2 R × h − margin. The signed height h is the
-- | top corner's y for the upper arm, or the negated bottom y for the
-- | lower arm.
leftBound ∷ Slope → Units → Units → Units → Units
leftBound slope margin edge height = divideRoundingDown
  (times scale edge <> times (2 * run) height <> negateUnits margin)
  scale
  where
  { run, fall } = dimensions slope
  scale = 2 * fall

-- | On the right, the bound is 2 F × x ≥ 2 F × e − 2 R × h + margin.
rightBound ∷ Slope → Units → Units → Units → Units
rightBound slope margin edge height = divideRoundingUp
  (times scale edge <> margin <> negateUnits (times (2 * run) height))
  scale
  where
  { run, fall } = dimensions slope
  scale = 2 * fall
