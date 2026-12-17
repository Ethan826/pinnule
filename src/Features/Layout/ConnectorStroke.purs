-- | The dashed stroke a pending clause hangs by (P3-T02a ruling 5), and
-- | the checks it passes once drawn: the drop has cleared the clause of
-- | the level, but not the stroke itself. Its butt caps lean with it, so
-- | the cap at the anchor rises above the anchor's line, right of the
-- | anchor, where no ray reaches (review 3, F1). So the stroke as drawn,
-- | caps and all, is refused if its interior meets a shape of the level
-- | or of the clause (`Domain.Contact`, the separating axis theorem),
-- | but for the strokes its anchor's ray and its port's ray carry as
-- | their support, the lines its ends sit on, which it is meant to meet
-- | (`ConnectorCrossesBody`; review 4, F1); or if it meets a ray the
-- | level or the clause keeps (`ConnectorCrossesRay`; review 2, N2;
-- | review 4, F3).
module Features.Layout.ConnectorStroke
  ( Ends
  , Hung
  , connectorFrom
  , strokeClear
  , connectorWidth
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import Data.Variant (Variant)
import Domain.Contact (besidesSupport, interiorsMeet)
import Domain.Diagram (Role(..))
import Domain.Extent (extentOf)
import Domain.Fragment (Fragment, unconnected)
import Domain.Geometry (Point, Units)
import Domain.Primitive (Primitive(..), segmentBounds, strokeWidth)
import Domain.Reserve (Reserving, raysMet)
import Domain.Shear (Stroke)
import Features.Layout.ConnectorFailure
  ( ConnectorErrors
  , ConnectorFailure(..)
  , connectorFailure
  )
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm, strokeFor)
import Domain.Slope (connector, cornerScale)
import Features.Layout.StrokePolygon (slantPolygonWith)

-- | Where a connector starts and ends.
type Ends = { anchor ∷ Point, port ∷ Point }

-- | A clause hung under its level with its connector, and the strokes
-- | the connector's ends sit on: those its anchor's ray carried, in the
-- | level, and those its port's ray carried, in the clause.
type Hung =
  { level ∷ Fragment
  , clause ∷ Fragment
  , connector ∷ Fragment
  , lines ∷ { anchor ∷ Array Stroke, port ∷ Array Stroke }
  }

-- | The dashed stroke from the anchor to the port, along the slant.
connectorFrom ∷ Style → Fragment → Ends → Fragment
connectorFrom style level ends = unconnected
  { bounds: segmentBounds segment
  , anchors: level.anchors
  , primitives: [ SegmentPrimitive segment ]
  , shapes: [ polygon ]
  , extent: extentOf (settingsOf style).bandHeight polygon
  , junctions: []
  , crossings: []
  }
  where
  segment =
    { from: ends.anchor, to: ends.port, stroke: strokeFor style Connector }
  polygon = slantPolygonWith cornerScale connector segment

-- | Nothing, or the refusal naming the anchor: the connector's stroke
-- | meeting a shape of the level or of the clause as hung, the lines its
-- | ends sit on excepted, or a ray the level or the clause keeps.
strokeClear
  ∷ ∀ r
  . Style
  → Ends
  → Hung
  → Either (Variant (ConnectorErrors r)) Unit
strokeClear style ends drawn = maybe (Right unit) (refusedAt ends.anchor)
  crossing
  where
  gap = sixteenthOfEm (settingsOf style)
  crossing
    | crossesBody drawn = Just ConnectorCrossesBody
    | raysMet gap [ keptRays drawn, strokeOnly drawn.connector ] =
        Just ConnectorCrossesRay
    | otherwise = Nothing

connectorWidth ∷ Style → Units
connectorWidth style = strokeWidth (strokeFor style Connector)

-- | Every ray the level and the clause keep, as one piece, so that they
-- | are compared with the connector alone, as the drop compared them with
-- | each other.
keptRays ∷ Hung → Record (Reserving ())
keptRays drawn =
  { shapes: [], rays: drawn.level.rays <> drawn.clause.rays, shelf: [] }

-- | The connector's stroke, reserving nothing.
strokeOnly ∷ Fragment → Record (Reserving ())
strokeOnly connector = { shapes: connector.shapes, rays: [], shelf: [] }

-- | The refusal of the connector hung from the anchor.
refusedAt
  ∷ ∀ r a
  . Point
  → (Point → ConnectorFailure)
  → Either (Variant (ConnectorErrors r)) a
refusedAt anchor failure = Left (connectorFailure (failure anchor))

-- | Whether the stroke meets a shape of the level other than the lines
-- | its anchor sits on, or one of the clause other than those its port
-- | sits on.
crossesBody ∷ Hung → Boolean
crossesBody drawn = Array.any meetsStroke
  ( besidesSupport drawn.lines.anchor drawn.level.shapes
      <> besidesSupport drawn.lines.port drawn.clause.shapes
  )
  where
  meetsStroke shape = Array.any (interiorsMeet shape) drawn.connector.shapes
