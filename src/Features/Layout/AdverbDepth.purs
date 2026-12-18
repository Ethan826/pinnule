-- | Bounds on the G4a figure's depth search, in steps beyond its first
-- | depth. The geometry of each candidate is checked by AdverbOffset.
module Features.Layout.AdverbDepth (lastStep, searchDepth) where

import Prelude

import Data.Either (Either(..))
import Data.Foldable (foldl)
import Data.Maybe (Maybe(..))
import Domain.Extent (CornerPoint)
import Domain.Geometry
  ( Point(..)
  , Units
  , divideRoundingUp
  , fromBigInt
  , fromInt
  , times
  , toBigInt
  )
import Domain.Slope (cornerPartsPerUnit, dimensions, phraseFigure)
import Features.Layout.AdverbDescenders (Shape)
import Features.Layout.AdverbPlacing (depthStep, receivingInset)
import Features.Layout.Descenders (Forbidden, leastClear)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)

halfRun ∷ Int
halfRun = (dimensions phraseFigure).run / 2

-- | The four reaches allowed for the initial offsets and both motions.
reachMultiplier ∷ Int
reachMultiplier = 4

-- | Let R bound the initial reaches, including the actual word ink,
-- | clearance, band height and receiving inset. After 4R of half-run
-- | motion, even the slower width floor for an object without attachments
-- | puts it past the upright and the fixed-height shapes. The adverb has
-- | moved down by more than twice their combined vertical reach, so its
-- | bands no longer constrain the object. The rising side has run ahead
-- | of a half-rate object by at least 4R less its initial offset and the
-- | horizontal projection of its height (each at most R). An attachment
-- | group or exceptional object follows the landing at full rate once
-- | its inset dominates the original floor. R12's extra horizontal fit
-- | clears the rising side at every depth and can only increase the
-- | object's separation from those fixed shapes and the adverb. At the
-- | bound the only possible remaining contacts are the upright against
-- | fixed shapes and the figure against the adverb's own dependents:
-- | the corresponding strokes only extend, so those cannot clear later.
-- | Shelf run endpoints are included separately by AdverbOffset.
-- | Search each lattice step outside the shelf's forbidden intervals
-- | and the runs certified by AdverbRuns. The extra fit can jump when
-- | a shape enters the rising stroke, so the receiving width alone
-- | cannot establish a forbidden run.
lastStep ∷ Style → Point → Array Shape → Units
lastStep style (Point junction) shapes = divideRoundingUp
  (times reachMultiplier reach)
  (min depthStep halfRun)
  where
  margin = sixteenthOfEm (settingsOf style)
  reach = foldl max margin (map shapeReach shapes) <> receivingInset style
    <> (settingsOf style).bandHeight
  shapeReach shape = shape.allowance <> margin
    <> foldl max mempty (map distance shape.polygon)

  distance ∷ CornerPoint → Units
  distance point = fromBigInt (ceiling (max (absolute x) (absolute y)))
    where
    x = point.x - toBigInt junction.x * cornerPartsPerUnit
    y = point.y - toBigInt junction.y * cornerPartsPerUnit
  absolute value = max value (negate value)
  ceiling value = negate (negate value / cornerPartsPerUnit)

-- | Visit the permitted lattice steps in their order, including the
-- | last. Shelf intervals forbid a range independently of the fit.
searchDepth
  ∷ ∀ failure value
  . failure
  → Units
  → Array Forbidden
  → (Units → Either failure (Maybe value))
  → Either failure value
searchDepth refusal last runs check = search (leastClear mempty runs)
  where
  search step = case result of
    Left failure → Left failure
    Right Nothing → search (next step)
    Right (Just found) → Right found
    where
    result
      | step > last = Left refusal
      | otherwise = check step
  next step = leastClear (step <> fromInt 1) runs
