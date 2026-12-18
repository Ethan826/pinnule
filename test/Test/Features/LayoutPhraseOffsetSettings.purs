-- | The settings of `Test.Features.LayoutPhraseOffset`'s fixtures: the
-- | reference settings at 1600 and the variants its reviewers asked for.
-- | Each is made when a check asks for it, not while a module loads
-- | (P2-T04e ruling 6).
module Test.Features.LayoutPhraseOffsetSettings
  ( reference
  , lowHang
  , heavyLight
  , wholeFigurePolygons
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Lazy (force)
import Data.Maybe (Maybe(..))
import Data.Tuple (Tuple(..))
import Domain.Diagram (Role(..))
import Domain.Geometry (Point(..), fromInt)
import Domain.Primitive (Primitive(..))
import Features.Layout.AdverbPlacing (figureAt, measuredFigure)
import Features.Layout.Style (Settings, settingsAt)
import Test.LayoutFixtures (referenceStyle)
import Test.Overlap (strokeRectangle)

-- | The reference settings at 1600.
reference ∷ Unit → Settings
reference _ = settingsAt (fromInt 1600)

-- | The reference settings with a text gap of 400 and a hang gap of 80.
lowHang ∷ Unit → Settings
lowHang _ = (reference unit) { textGap = fromInt 400, hangGap = fromInt 80 }

-- | A text gap of 400, a hang gap of 76, a word padding of 1 and a light
-- | stroke of 150.
heavyLight ∷ Unit → Settings
heavyLight _ = settings
  { textGap = fromInt 400
  , hangGap = fromInt 76
  , wordPadding = fromInt 1
  , lines = settings.lines
      { secondary = settings.lines.secondary { width = fromInt 150 } }
  }
  where
  settings = reference unit

-- | Compare the occupied polygons with the oracle's four exact corners
-- | of the actual centerlines. A truncated stroke changes the fit even
-- | when its SVG centerline is unchanged.
wholeFigurePolygons ∷ Unit → Either String Boolean
wholeFigurePolygons _ = do
  style ← force referenceStyle
  let
    junction = Point { x: fromInt 4000, y: fromInt 5000 }
    figure = measuredFigure style
      (figureAt style Secondary junction (fromInt 2079))
  pure (Array.all matches [ figure.upright, figure.rising ])
  where
  matches fragment = case fragment.primitives, fragment.shapes of
    [ SegmentPrimitive segment ], [ polygon ] → matchesStroke segment polygon
    _, _ → false
  matchesStroke segment polygon =
    map ordered (strokeRectangle segment) == Just (ordered polygon)
  ordered = Array.sortWith coordinate
  coordinate point = Tuple point.x point.y
