-- | A conjunct's span and its reserved line during stacking.
module Features.Layout.ForkSpan (spanOf, stackableWith) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldl, maximum, minimum)
import Data.Maybe (fromMaybe)
import Domain.Diagram (Fork)
import Domain.Extent (CornerPoint, bandsOf, columnsOf, merge, noExtent)
import Domain.Geometry (Point(..), Units)
import Features.Layout.ForkFrame (Edges, Span, stripOf)
import Features.Layout.ForkStack (StackedClear)
import Features.Layout.Line (Measured)
import Features.Layout.StrokePolygon (levelPolygon)
import Features.Layout.Style (Style, settingsOf, strokeFor)

-- | The extent's horizontal extremes, the line's end and its gaps.
spanOf ∷ Measured → Span
spanOf conjunct =
  { end
  , low: fromMaybe mempty (minimum lefts)
  , high: fromMaybe end (maximum rights)
  , gaps: conjunct.gaps
  }
  where
  Point right = conjunct.fragment.anchors.right
  end = right.x
  bands = bandsOf conjunct.fragment.extent
  lefts = map _.interval.left bands
  rights = map _.interval.right bands

-- | Reserve the line's strip along with the conjunct's own shapes.
stackableWith ∷ Style → Fork → Edges → Measured → Units → Units → StackedClear
stackableWith style fork edges conjunct room least =
  { columns: foldl merge noExtent (map (columnsOf height) shapes)
  , room
  , least
  , reserved:
      { shapes, rays: conjunct.fragment.rays, shelf: conjunct.fragment.shelf }
  }
  where
  height = (settingsOf style).bandHeight
  shapes = shapesWith style fork edges conjunct

shapesWith ∷ Style → Fork → Edges → Measured → Array (Array CornerPoint)
shapesWith style fork edges conjunct = Array.snoc conjunct.fragment.shapes
  ( levelPolygon
      { from: Point { x: reserved.from, y: mempty }
      , to: Point { x: reserved.to, y: mempty }
      , stroke: strokeFor style fork.role
      }
  )
  where
  reserved = stripOf fork.sides edges (spanOf conjunct)
