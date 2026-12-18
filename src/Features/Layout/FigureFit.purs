-- | G4a R12: at each depth move the receiving object right just far
-- | enough to clear the rising side, keeping its internal placement.
-- | As in the descender fit, the separating axis theorem gives one open
-- | interval of forbidden horizontal translations for each pair of
-- | convex polygons. Find its upper end by binary search when the
-- | current translation lies in it. Each advance leaves at least one
-- | such interval forever, so the pass terminates and skips no clear
-- | translation (see Features.Layout.Descenders).
module Features.Layout.FigureFit (fitFigure, movedShapes) where

import Prelude

import Data.Foldable (foldl)
import Data.Maybe (fromMaybe)
import Domain.Contact (rightShift)
import Domain.Extent (CornerPoint)
import Domain.Geometry
  ( Offset(..)
  , Units
  )
import Domain.Translation (translateCornerPoint)
import Features.Layout.AdverbDescenders (Shape)
import Features.Layout.AdverbPlacing (Figure)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)

fitFigure ∷ Style → Figure → Array Shape → Units
fitFigure style figure object = fitted mempty
  where
  margin = sixteenthOfEm (settingsOf style)
  fitted distance =
    if next == distance then distance else fitted next
    where
    next = foldl fit distance figure.rising.shapes
  fit distance side = foldl (fitShape margin side) distance object

movedShapes ∷ Units → Array Shape → Array Shape
movedShapes distance object =
  if distance == mempty then object else map moved object
  where
  moved shape = shape { polygon = movedPolygon distance shape.polygon }

fitShape ∷ Units → Array CornerPoint → Units → Shape → Units
fitShape margin side distance shape = distance <> fromMaybe mempty shift
  where
  gap = margin <> shape.allowance
  shift = rightShift gap side (movedPolygon distance shape.polygon)

movedPolygon ∷ Units → Array CornerPoint → Array CornerPoint
movedPolygon distance polygon =
  if distance == mempty then polygon
  else map (translateCornerPoint offset) polygon
  where
  offset = Offset { x: distance, y: mempty }
