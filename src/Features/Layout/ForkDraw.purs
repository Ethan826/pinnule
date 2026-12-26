-- | Draw a fork's frame apart from its merged segment. Each conjunct is
-- | lowered to its line. The arms, dashed joiner, conjunctions, and any
-- | correlative link contribute shapes to the body's extent, so neighboring
-- | content clears them along with the conjunct lines.
module Features.Layout.ForkDraw
  ( Roles
  , bodyOf
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Traversable (traverse)
import Data.Maybe (maybe)
import Domain.Diagram (Role)
import Domain.Fragment (Fragment, extentOfShapes, lower, unconnected)
import Domain.Geometry (Point(..), Units, boxOf, fromInt)
import Domain.Primitive (Primitive(..))
import Domain.Slope (Slope)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.ForkFrame (Frame, Line)
import Features.Layout.ForkLabels (Link, PlacedLabel)
import Features.Layout.ForkStrokes (Piece, level, lineStretches, straight)
import Features.Layout.Reserved (overlayClear)
import Features.Layout.Style (Style, settingsOf, strokeFor)
import Features.Layout.TextBox (uprightBoundsBox, uprightTextPolygon)

-- | The roles of the conjunct lines and of the joiner and correlative
-- | link. An arm drawn separately takes its own stroke from the frame.
type Roles = { role ∷ Role, joinerRole ∷ Role }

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

-- | The joiner, from the first line to the last.
joinerPiece ∷ Style → Role → Frame → Either LayoutFailure Piece
joinerPiece style role frame = straight frame.slope
  { from: Point { x: frame.joiner.x, y: frame.joiner.top }
  , to: Point { x: frame.joiner.x, y: frame.joiner.bottom }
  , stroke: strokeFor style role
  }

-- | A vertical label with its bounds grown by the angle allowance.
labelPiece ∷ Style → PlacedLabel → Piece
labelPiece style label =
  { bounds: uprightBoundsBox label.direction label.size label.start
  , primitives:
      [ LabelPrimitive
          { text: label.text
          , start: label.start
          , fontSize: (settingsOf style).fontSize
          , direction: label.direction
          }
      ]
  , shapes: [ uprightTextPolygon label.direction label.size label.start ]
  }

-- | The correlative's dashed line.
linkPiece ∷ Slope → Style → Role → Link → Either LayoutFailure Piece
linkPiece slope style role link = straight slope (level style role from to)
  where
  from = Point { x: link.from, y: link.y }
  to = Point { x: link.to, y: link.y }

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
