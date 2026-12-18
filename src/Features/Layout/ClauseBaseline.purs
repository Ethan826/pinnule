-- | A clause's baseline in pieces around its undrawn gaps.
module Features.Layout.ClauseBaseline (baselineOf) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (foldl)
import Data.Maybe (maybe)
import Domain.Diagram (Role)
import Domain.Fragment (Fragment, overlayAll)
import Domain.Geometry (Point(..))
import Domain.Primitive (Segment)
import Features.Layout.Line (Measured, linePieces)
import Features.Layout.PortRun (segmentFragment)
import Features.Layout.Style (Style, strokeFor)

-- | The clause's baseline, in pieces, in the role given.
baselineOf ∷ Style → Role → Measured → Fragment
baselineOf style role measured = foldl joined first rest
  where
  fragment = measured.fragment
  Point left = fragment.anchors.left
  pieces = map (segmentFragment style) (baselineSegments style role measured)
  first = maybe (segmentFragment style (emptyAt left)) identity
    (Array.head pieces)
  rest = Array.drop 1 pieces
  joined so next = overlayAll fragment.anchors
    (NonEmptyArray.cons' so [ next ])
  emptyAt point =
    { from: Point point, to: Point point, stroke: strokeFor style role }

-- | The baseline's pieces, between its gaps, in the role given.
baselineSegments ∷ Style → Role → Measured → Array Segment
baselineSegments style role measured =
  map segmentAt (linePieces left.x right.x measured.gaps)
  where
  Point left = measured.fragment.anchors.left
  Point right = measured.fragment.anchors.right
  segmentAt piece =
    { from: Point { x: piece.from, y: left.y }
    , to: Point { x: piece.to, y: left.y }
    , stroke: strokeFor style role
    }

