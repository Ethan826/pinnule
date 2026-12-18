-- | Skip an initial run of blocked depths for a centered object with
-- | no attachments or reservations. Its unfitted words translate by
-- | between zero and half the landing's advance (ObjectCenter). R12
-- | can jump farther, but if each object shape has a vertical edge,
-- | moving all shapes past the rising side's rightmost corner by the
-- | margin clears on the level axis. The least fit cannot exceed that
-- | bound. That corner moves right one figure run per depth step.
-- | Thus at step k the actual translation lies between zero and the
-- | initial right bound plus k runs. On each separating axis the
-- | translations causing a clash form an open interval (Descenders).
-- | A pair that clashes at both motion bounds must clash throughout
-- | them. Along either bound its blocked depths also form an interval,
-- | so binary search finds the end of their common initial run. Only
-- | these certified depths are skipped, even when the fit jumps.
-- | The caller has checked step zero and found it blocked, so one step
-- | is safe even without a certificate. Permanent contacts only grow
-- | as the two figure sides lengthen (AdverbDepth).
module Features.Layout.AdverbRuns (blockedBefore) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldl, maximum, minimum)
import Data.Maybe (fromMaybe)
import Domain.Contact (apartBy)
import Domain.Extent (CornerPoint)
import Domain.Geometry
  ( Offset(..)
  , Units
  , divideRoundingDown
  , fromBigInt
  , fromInt
  , times
  , toBigInt
  )
import Domain.Slope (cornerPartsPerUnit, dimensions, phraseFigure)
import Domain.Translation (translateCornerPoint)
import Features.Layout.AdverbDescenders (Shape)
import Features.Layout.AdverbPlacing (Figure, depthStep)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)

oneStep ∷ Units
oneStep = fromInt 1

blockedBefore
  ∷ Style → Units → Figure → Array Shape → Array Shape → Units
blockedBefore style last figure object adverb =
  if Array.all hasVerticalEdge object then endOfRun unit else oneStep
  where
  endOfRun _ = foldl max oneStep ends
    where
    margin = sixteenthOfEm (settingsOf style)
    bound = rightBound margin figure object
    ends = do
      fixed ← object
      moving ← adverb
      pure (pairEnd margin last bound fixed moving)

-- | The whole horizontal translation that puts every object shape to
-- | the right of the rising side, with its angle allowance and margin.
rightBound ∷ Units → Figure → Array Shape → Units
rightBound margin figure object = foldl max mempty (map shiftOf object)
  where
  end = fromMaybe zero (maximum (map _.x (join figure.rising.shapes)))
  shiftOf shape = fromBigInt (ceiling (end + gap shape - start shape))
  start shape = fromMaybe zero (minimum (map _.x shape.polygon))
  gap shape = toBigInt (margin <> shape.allowance) * cornerPartsPerUnit
  ceiling distance = negate (negate distance / cornerPartsPerUnit)

-- | A vertical edge supplies the level separating axis to apartBy.
hasVerticalEdge ∷ Shape → Boolean
hasVerticalEdge shape = Array.any identity (Array.zipWith upright polygon next)
  where
  polygon = shape.polygon
  next = Array.drop 1 polygon <> Array.take 1 polygon
  upright from to = from.x == to.x && from.y /= to.y

pairEnd ∷ Units → Units → Units → Shape → Shape → Units
pairEnd margin last bound fixed moving =
  if blocked mempty then firstOutside blocked mempty end else mempty
  where
  end = last <> oneStep
  blocked step = not (apartBy gap fixed.polygon lowered)
    && not (apartBy gap rightmost lowered)
    where
    lowered = moved mempty (times depthStep step) moving.polygon
    rightmost = moved (bound <> times (dimensions phraseFigure).run step)
      mempty
      fixed.polygon
  gap = margin <> fixed.allowance <> moving.allowance

moved ∷ Units → Units → Array CornerPoint → Array CornerPoint
moved x y = map (translateCornerPoint (Offset { x, y }))

-- | The lower step clashes. The exclusive upper bound either clears
-- | or is one past the last permissible depth.
firstOutside ∷ (Units → Boolean) → Units → Units → Units
firstOutside blocked low high =
  if low <> oneStep >= high then high else bisect unit
  where
  middle = divideRoundingDown (low <> high) 2
  bisect _ =
    if blocked middle then firstOutside blocked middle high
    else firstOutside blocked low middle
