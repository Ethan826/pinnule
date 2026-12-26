-- | A fork's stroked stretches, with the geometry of their square
-- | ends and mitered joins.
module Features.Layout.ForkStrokes (Piece, lineStretches, straight, level) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either)
import Data.Maybe (Maybe(..), maybe', maybe)
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..), uncurry)
import Domain.Diagram (Role)
import Domain.Extent (CornerPoint)
import Domain.Geometry (Box, Point(..), Units)
import Domain.Primitive
  ( Corner
  , Polyline
  , Primitive(..)
  , Segment
  , Stroke
  , cornerBounds
  , polylineBounds
  , polylineCorners
  , polylineSegments
  , segmentBounds
  )
import Domain.Slope (Slope, cornerPartsPerUnit, cornerScale)
import Features.Layout.Failure (LayoutFailure, unsupportedArm)
import Features.Layout.ForkArm (tuckedStart)
import Features.Layout.ForkFrame (Frame, Line)
import Features.Layout.Line (linePieces)
import Features.Layout.StrokeJoin (miterPolygonWith)
import Features.Layout.StrokePolygon (strokePolygonWith)
import Features.Layout.Style (Style, strokeFor)

-- | A drawn piece: its box, its primitives and its exact shapes.
type Piece =
  { bounds ∷ Box
  , primitives ∷ Array Primitive
  , shapes ∷ Array (Array CornerPoint)
  }

-- | The apexes a stretch meets, if any.
type Ends = { opening ∷ Maybe Point, closing ∷ Maybe Point }

-- | A line in its pieces, less its gaps. Only the first stretch can
-- | carry an opening arm, and only the last can carry a closing arm.
lineStretches ∷ Style → Role → Frame → Line → Either LayoutFailure (Array Piece)
lineStretches style role frame line =
  traverse (uncurry pieceAt) (Array.mapWithIndex Tuple stretches)
  where
  stretches = linePieces line.from line.to line.gaps
  lastIndex = Array.length stretches - 1
  pieceAt index stretch = stretchPiece frame.slope (strokeOf stretch)
    (apexesAt index)
    frame.lightArm
  apexesAt index =
    { opening: map apexAt (openingAt index)
    , closing: map apexAt (closingAt index)
    }
  openingAt index
    | line.outer && index == 0 = frame.opening
    | otherwise = Nothing
  closingAt index
    | line.outer && index == lastIndex = frame.closing
    | otherwise = Nothing
  strokeOf stretch = level style role (onLine stretch.from) (onLine stretch.to)
  onLine x = Point { x, y: line.y }

straight ∷ Slope → Segment → Either LayoutFailure Piece
straight slope segment = do
  polygon ← strokePolygon slope segment
  pure
    { bounds: segmentBounds segment
    , primitives: [ SegmentPrimitive segment ]
    , shapes: [ polygon ]
    }

level ∷ Style → Role → Point → Point → Segment
level style role from to = { from, to, stroke: strokeFor style role }

-- | One stretch of a line, turning from or into the apexes given.
stretchPiece
  ∷ Slope → Segment → Ends → Maybe Stroke → Either LayoutFailure Piece
stretchPiece slope line ends arm = maybe' kept printed arm
  where
  kept _ = keptStretch slope line ends
  printed light
    | light == line.stroke = miteredStretch slope line ends
    | otherwise = tuckedStretch slope line ends light

apexAt ∷ Units → Point
apexAt x = Point { x, y: mempty }

keptStretch ∷ Slope → Segment → Ends → Either LayoutFailure Piece
keptStretch slope line ends = case ends.opening, ends.closing of
  Just opening, Just closing → withBoth opening closing
  Just opening, Nothing → openingCorner slope line opening
  Nothing, Just closing → closingCorner slope line closing
  Nothing, Nothing → straight slope line
  where
  withBoth opening closing = do
    piece ← openingCorner slope line opening
    withArm slope piece { from: line.to, to: closing, stroke: line.stroke }

miteredStretch ∷ Slope → Segment → Ends → Either LayoutFailure Piece
miteredStretch slope line ends = case ends.opening, ends.closing of
  Just opening, Just closing → withBoth opening closing
  _, _ → keptStretch slope line ends
  where
  withBoth opening closing = polylinePiece slope
    { from: opening
    , firstCorner: line.from
    , secondCorner: line.to
    , to: closing
    , stroke: line.stroke
    }

tuckedStretch ∷ Slope → Segment → Ends → Stroke → Either LayoutFailure Piece
tuckedStretch slope line ends light = do
  piece ← straight slope line
  opened ← maybe (pure piece) (addOpening piece) ends.opening
  maybe (pure opened) (addClosing opened) ends.closing
  where
  addOpening piece apex = withArm slope piece
    { from: apex, to: tuckedStart slope light line.from apex, stroke: light }
  addClosing piece apex = withArm slope piece
    { from: tuckedStart slope light line.to apex, to: apex, stroke: light }

openingCorner ∷ Slope → Segment → Point → Either LayoutFailure Piece
openingCorner slope line apex =
  cornerPiece slope
    { from: apex, corner: line.from, to: line.to, stroke: line.stroke }

closingCorner ∷ Slope → Segment → Point → Either LayoutFailure Piece
closingCorner slope line apex =
  cornerPiece slope
    { from: line.from, corner: line.to, to: apex, stroke: line.stroke }

withArm ∷ Slope → Piece → Segment → Either LayoutFailure Piece
withArm slope piece segment = do
  polygon ← strokePolygon slope segment
  pure
    ( piece
        { bounds = piece.bounds <> segmentBounds segment
        , primitives = Array.snoc piece.primitives (SegmentPrimitive segment)
        , shapes = Array.snoc piece.shapes polygon
        }
    )

-- | A corner, its two strokes and its mitered join.
cornerPiece ∷ Slope → Corner → Either LayoutFailure Piece
cornerPiece slope corner = do
  first ← strokePolygon slope { from: corner.from, to: corner.corner, stroke }
  second ← strokePolygon slope { from: corner.corner, to: corner.to, stroke }
  miter ← lmap badRun (miterPolygonWith cornerScale slope corner)
  pure
    { bounds: cornerBounds corner
    , primitives: [ CornerPrimitive corner ]
    , shapes: [ first, second, miter ]
    }
  where
  stroke = corner.stroke

-- | One path with three strokes and the miter at each turn.
polylinePiece ∷ Slope → Polyline → Either LayoutFailure Piece
polylinePiece slope path = do
  strokes ← traverse (strokePolygon slope) (polylineSegments path)
  first ← miter corners.first
  second ← miter corners.second
  pure
    { bounds: polylineBounds path
    , primitives: [ PolylinePrimitive path ]
    , shapes: strokes <> [ first, second ]
    }
  where
  corners = polylineCorners path
  miter = lmap badRun <<< miterPolygonWith cornerScale slope

strokePolygon ∷ Slope → Segment → Either LayoutFailure (Array CornerPoint)
strokePolygon slope = lmap badRun <<< strokePolygonWith cornerScale slope

badRun ∷ CornerPoint → LayoutFailure
badRun run = unsupportedArm { x: whole run.x, y: whole run.y }
  where
  whole part = part / cornerPartsPerUnit
