-- | What a fork draws besides its merged segment (P2-T04 ruling 4), from
-- | its frame (`Features.Layout.ForkFrame`): each conjunct lowered to its
-- | line, each line, each outer line turning into its arm at a mitered
-- | corner (`Domain.Primitive`, `Corner`), the dashed joiner, the labels
-- | reading down the page and the correlative's dashed line. Every stroke
-- | and label is a shape of the body's extent, so the clause's fit and the
-- | clearance oracle see them as they see any other (ruling 4).
module Features.Layout.ForkDraw
  ( Roles
  , bodyOf
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either)
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..), uncurry)
import Data.Maybe (Maybe(..), maybe)
import Domain.Diagram (Role)
import Domain.Extent (CornerPoint)
import Domain.Fragment (Fragment, extentOfShapes, lower, unconnected)
import Domain.Geometry (Box, Point(..), Units, boxOf, fromInt)
import Domain.Primitive
  ( Corner
  , Primitive(..)
  , Segment
  , cornerBounds
  , downward
  , segmentBounds
  )
import Domain.Slope (Slope, cornerPartsPerUnit, cornerScale)
import Features.Layout.Failure (LayoutFailure, unsupportedArm)
import Features.Layout.ForkFrame (Frame, Line)
import Features.Layout.ForkLabels (Link, PlacedLabel)
import Features.Layout.Line (linePieces)
import Features.Layout.Reserved (overlayClear)
import Features.Layout.StrokeJoin (miterPolygonWith)
import Features.Layout.StrokePolygon (strokePolygonWith)
import Features.Layout.Style (Style, settingsOf, strokeFor)
import Features.Layout.TextBox (uprightBoundsBox, uprightTextPolygon)

-- | The roles of a fork's lines and arms, and of its joiner and a
-- | correlative's line.
type Roles = { role ∷ Role, joinerRole ∷ Role }

-- | A drawn piece: its box, its primitives and its exact shapes.
type Piece =
  { bounds ∷ Box
  , primitives ∷ Array Primitive
  , shapes ∷ Array (Array CornerPoint)
  }

zeroPoint ∷ Point
zeroPoint = Point { x: fromInt 0, y: fromInt 0 }

-- | The body, its apex or apexes on the line y = 0, each conjunct given
-- | with its line at y = 0 and lowered to its own; refused by name if an
-- | arm, a line, the joiner, a label or the correlative's line meets a
-- | ray a conjunct leaves, which the stacking does not see (P3-T02a
-- | ruling 3; review 2, N2): they are drawn where the frame puts them,
-- | so none can move clear (`Features.Layout.Reserved`).
bodyOf
  ∷ Style → Roles → Frame → Array Fragment → Either LayoutFailure Fragment
bodyOf style roles frame conjuncts = do
  drawn ← map (fragmentOf style) <$> pieces style roles frame
  overlayClear style "a fork's arms, joiner and labels" origin.anchors
    (NonEmptyArray.cons' origin (lowered <> drawn))
  where
  height = (settingsOf style).bandHeight
  lowered = Array.zipWith (lowerTo height) frame.lines conjuncts
  origin = fragmentOf style
    { bounds: boxOf zeroPoint zeroPoint, primitives: [], shapes: [] }

-- | Every piece but the conjuncts: lines and arms, the joiner, the
-- | labels and the correlative's line.
pieces ∷ Style → Roles → Frame → Either LayoutFailure (Array Piece)
pieces style roles frame = do
  stretches ← Array.concat <$> traverse line frame.lines
  joiner ← joinerPiece style roles.joinerRole frame
  link ← traverse (linkPiece frame.slope style roles.joinerRole) frame.link
  pure (stretches <> [ joiner ] <> labels <> maybe [] pure link)
  where
  line = lineStretches style roles.role frame
  labels = map (labelPiece style) frame.labels

-- | A line in its pieces, less its gaps: an inner line's each a level
-- | stroke; an outer line's first turning from the opening apex's arm and
-- | its last into the closing apex's arm, the second a stroke of its own
-- | when the line has both.
lineStretches ∷ Style → Role → Frame → Line → Either LayoutFailure (Array Piece)
lineStretches style role frame line =
  traverse (uncurry pieceAt) (Array.mapWithIndex Tuple stretches)
  where
  stretches = linePieces line.from line.to line.gaps
  lastIndex = Array.length stretches - 1
  pieceAt index stretch = stretchPiece frame.slope style role (apexesAt index)
    (pointsOf stretch)
  apexesAt index = { opening: openingAt index, closing: closingAt index }
  openingAt index
    | line.outer && index == 0 = frame.opening
    | otherwise = Nothing
  closingAt index
    | line.outer && index == lastIndex = frame.closing
    | otherwise = Nothing
  pointsOf stretch = { from: onLine stretch.from, to: onLine stretch.to }
  onLine x = Point { x, y: line.y }

-- | One stretch of a line, turning from or into the apexes given.
stretchPiece
  ∷ Slope
  → Style
  → Role
  → { opening ∷ Maybe Units, closing ∷ Maybe Units }
  → { from ∷ Point, to ∷ Point }
  → Either LayoutFailure Piece
stretchPiece slope style role apexes stretch =
  case apexes.opening, apexes.closing of
    Just opening, Nothing → cornered (apexAt opening) from to
    Nothing, Just closing → cornered from to (apexAt closing)
    Just opening, Just closing → bothArms opening closing
    Nothing, Nothing → straight slope (level style role from to)
  where
  from = stretch.from
  to = stretch.to
  apexAt x = Point { x, y: fromInt 0 }
  bothArms opening closing = do
    piece ← cornered (apexAt opening) from to
    withArm piece (level style role to (apexAt closing))
  stroke = strokeFor style role
  cornered start at end =
    cornerPiece slope { from: start, corner: at, to: end, stroke }
  withArm piece segment = do
    polygon ← strokePolygon slope segment
    pure
      ( piece
          { bounds = piece.bounds <> segmentBounds segment
          , primitives = Array.snoc piece.primitives (SegmentPrimitive segment)
          , shapes = Array.snoc piece.shapes polygon
          }
      )

-- | The joiner, from the first line to the last.
joinerPiece ∷ Style → Role → Frame → Either LayoutFailure Piece
joinerPiece style role frame = straight frame.slope
  { from: Point { x: frame.joiner.x, y: frame.joiner.top }
  , to: Point { x: frame.joiner.x, y: frame.joiner.bottom }
  , stroke: strokeFor style role
  }

-- | A label reading down the page; its bounds grown by the allowance.
labelPiece ∷ Style → PlacedLabel → Piece
labelPiece style label =
  { bounds: uprightBoundsBox label.size label.start
  , primitives:
      [ LabelPrimitive
          { text: label.text
          , start: label.start
          , fontSize: (settingsOf style).fontSize
          , direction: downward
          }
      ]
  , shapes: [ uprightTextPolygon label.size label.start ]
  }

-- | The correlative's dashed line.
linkPiece ∷ Slope → Style → Role → Link → Either LayoutFailure Piece
linkPiece slope style role link = straight slope (level style role from to)
  where
  from = Point { x: link.from, y: link.y }
  to = Point { x: link.to, y: link.y }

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

straight ∷ Slope → Segment → Either LayoutFailure Piece
straight slope segment = do
  polygon ← strokePolygon slope segment
  pure
    { bounds: segmentBounds segment
    , primitives: [ SegmentPrimitive segment ]
    , shapes: [ polygon ]
    }

strokePolygon ∷ Slope → Segment → Either LayoutFailure (Array CornerPoint)
strokePolygon slope = lmap badRun <<< strokePolygonWith cornerScale slope

badRun ∷ CornerPoint → LayoutFailure
badRun run = unsupportedArm { x: whole run.x, y: whole run.y }
  where
  whole part = part / cornerPartsPerUnit

level ∷ Style → Role → Point → Point → Segment
level style role from to = { from, to, stroke: strokeFor style role }

fragmentOf ∷ Style → Piece → Fragment
fragmentOf style piece = unconnected
  { bounds: piece.bounds
  , anchors:
      { left: zeroPoint
      , right: zeroPoint
      , attachments: []
      , marked: { first: zeroPoint, last: zeroPoint }
      }
  , primitives: piece.primitives
  , shapes: piece.shapes
  , extent: extentOfShapes (settingsOf style).bandHeight piece.shapes
  , junctions: []
  , crossings: []
  }

-- | A conjunct lowered from y = 0 to its line, its extent rebuilt there.
lowerTo ∷ Units → Line → Fragment → Fragment
lowerTo height line fragment = lower height line.y fragment
