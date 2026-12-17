-- | The connectors of a whole drawing with relative clauses, found from
-- | its primitives alone (P3-T02b): each dashed segment running along
-- | (33, 56), down and to the right, and checked by the independent check
-- | (`Test.ConnectorChecks.crossingFaults`) against every other primitive
-- | of the drawing, the other connectors included, at every level at once.
module Test.RelativeConnectors
  ( connectorsOf
  , connectorFaultsOf
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Domain.Geometry (Point(..), toBigInt)
import Domain.Primitive
  ( Drawing
  , Pattern(..)
  , Primitive(..)
  , Segment
  , strokePattern
  )
import Domain.TextMetrics (TextMetrics)
import JS.BigInt as BigInt
import Test.ConnectorChecks (crossingFaults)

-- | Every connector the drawing holds, in drawing order.
connectorsOf ∷ Drawing → Array Segment
connectorsOf drawing = Array.mapMaybe connectorOf drawing.primitives
  where
  connectorOf primitive = case primitive of
    SegmentPrimitive segment
      | isConnector segment → Just segment
    _ → Nothing

-- | Each connector crossing any other primitive, the level lines through
-- | its ends excepted.
connectorFaultsOf ∷ TextMetrics → Drawing → Array String
connectorFaultsOf metrics drawing = do
  connector ← connectorsOf drawing
  crossingFaults metrics connector
    ( Array.filter (notThe connector)
        drawing.primitives
    )
  where
  notThe connector primitive = case primitive of
    SegmentPrimitive segment → segment /= connector
    _ → true

-- | A dashed segment along (33, 56), down to the right or up to the left.
isConnector ∷ Segment → Boolean
isConnector segment = strokePattern segment.stroke /= Solid
  && dx * fall == dy * runPart
  && dx * dy > zero
  where
  Point from = segment.from
  Point to = segment.to
  dx = toBigInt to.x - toBigInt from.x
  dy = toBigInt to.y - toBigInt from.y
  runPart = BigInt.fromInt 33
  fall = BigInt.fromInt 56
