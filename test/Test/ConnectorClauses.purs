-- | Synthetic clauses for the tests of P3-T02a (ruling 6), shaped as a
-- | subject relative is ("They that touch pitch", HL 59.1): a top line
-- | holding the connecting word and, just after it, an upright divider
-- | crossing the line, as the subject-predicate divider does; the port
-- | at that line's right end, the line lengthened by the port rule
-- | (`lengthenToClearRay`, R2-1) until the port's upward ray clears the
-- | word and the divider by an em / 16; the predicate's line running on
-- | from the port, and a bottom line and a left side closing a rectangle
-- | of strokes below. The port's ray carries the top line and the
-- | predicate's line as drawn, the lines the connector ends on (review
-- | 4, F1).
module Test.ConnectorClauses
  ( ClauseShape
  , clauseFragment
  , portLine
  ) where

import Prelude

import Data.Bifunctor (lmap)
import Data.Either (Either)
import Data.Foldable (foldl)
import Domain.Diagram (Role(..))
import Domain.Fragment (Drawn, Fragment, extentOfShapes, unconnected)
import Domain.Geometry
  ( Point(..)
  , Units
  , divideRoundingUp
  , fromInt
  , negateUnits
  )
import Domain.Primitive
  ( Primitive(..)
  , Segment
  , rightward
  , segmentBounds
  , strokeWidth
  )
import Domain.Shear (Heading(..), Stroke, rayOn)
import Features.Layout.Connector (lengthenToClearRay)
import Features.Layout.Style
  ( Style
  , halfStroke
  , hundredths
  , markLength
  , settingsOf
  , tallLetterOf
  , sixteenthOfEm
  , sizeOf
  , strokeFor
  )
import Features.Layout.StrokePolygon (levelPolygon, uprightPolygon)
import Features.Layout.TextBox (TextSize, levelTextBox, levelTextPolygon)

-- | A clause's word, how far its top line starts left of the origin, how
-- | far its predicate's line runs on past the port, and how far below
-- | the top its bottom line lies, in units.
type ClauseShape = { word ∷ String, width ∷ Int, right ∷ Int, depth ∷ Int }

-- | The line holding the word, the word's start, and the divider after
-- | it, before the port rule moves the line's right end.
type PortLine = { line ∷ Segment, start ∷ Point, divider ∷ Segment }

-- | The clause, its origin at the top line's left end plus `width`.
clauseFragment ∷ Style → ClauseShape → Either String Fragment
clauseFragment style shape = drawnClause style shape
  <$> lmap show (sizeOf style shape.word)

-- | The line holding the word, its start, and the divider just after it,
-- | the line ending at the divider or at the origin, whichever is
-- | further right.
portLine ∷ Style → ClauseShape → TextSize → PortLine
portLine style shape size =
  { line: { from: at left zero, to: at end zero, stroke: primary }
  , start: at wordX (negateUnits settings.textGap)
  , divider:
      { from: at dividerX (negateUnits (fromEdge settings.subjectDividerRise))
      , to: at dividerX (fromEdge settings.subjectDividerDrop)
      , stroke: primary
      }
  }
  where
  settings = settingsOf style
  fromEdge length = halfStroke style Primary <>
    divideRoundingUp (markLength (tallLetterOf style) length) hundredths
  primary = strokeFor style Primary
  zero = fromInt 0
  left = negateUnits (fromInt shape.width)
  wordX = left <> settings.wordPadding
  dividerX = wordX <> size.advance <> sixteenthOfEm settings
  end = max zero dividerX

drawnClause ∷ Style → ClauseShape → TextSize → Fragment
drawnClause style shape size = (unconnected (drawnWith style shape size port))
  { ports = [ port ]
  , rays = [ rayOn Upward width port (portLines style shape size port) ]
  }
  where
  width = strokeWidth (strokeFor style Connector)
  planned = portLine style shape size
  port = lengthenToClearRay
    { margin: sixteenthOfEm (settingsOf style), width }
    { port: planned.line.to, lines: [ levelPolygon planned.line ] }
    [ levelTextPolygon size planned.start, uprightPolygon planned.divider ]

-- | The strokes the port sits on, as drawn: the top line ending there and
-- | the predicate's line starting there.
portLines ∷ Style → ClauseShape → TextSize → Point → Array Stroke
portLines style shape size port = map levelPolygon
  [ lines.top, lines.predicate ]
  where
  lines = linesOf style shape size port

-- | The top line, to the port, and the predicate's, on from it.
linesOf
  ∷ Style
  → ClauseShape
  → TextSize
  → Point
  → { top ∷ Segment, predicate ∷ Segment, far ∷ Point }
linesOf style shape size port =
  { top, predicate: top { from = port, to = far }, far }
  where
  planned = portLine style shape size
  far = at (xOf port <> fromInt shape.right) (fromInt 0)
  top = planned.line { to = port }

-- | Everything the clause draws, its port where the port rule put it.
drawnWith
  ∷ Style
  → ClauseShape
  → TextSize
  → Point
  → Drawn
drawnWith style shape size port =
  { bounds: foldl append (levelTextBox size planned.start)
      (map segmentBounds segments)
  , anchors:
      { left: planned.line.from
      , right: far
      , attachments: []
      , marked: { first: planned.line.from, last: far }
      }
  , primitives: map SegmentPrimitive segments <> [ label ]
  , shapes
  , extent: extentOfShapes settings.bandHeight shapes
  , junctions: []
  , crossings: []
  }
  where
  settings = settingsOf style
  planned = portLine style shape size
  depth = fromInt shape.depth
  { top, predicate, far } = linesOf style shape size port
  bottom = top
    { from = at (xOf planned.line.from) depth, to = at (xOf far) depth }
  side = top { to = at (xOf planned.line.from) depth }
  segments = [ top, predicate, bottom, side, planned.divider ]
  shapes = map levelPolygon [ top, predicate, bottom ]
    <> map uprightPolygon [ side, planned.divider ]
    <> [ levelTextPolygon size planned.start ]
  label = LabelPrimitive
    { text: shape.word
    , start: planned.start
    , fontSize: settings.fontSize
    , direction: rightward
    }

at ∷ Units → Units → Point
at x y = Point { x, y }

xOf ∷ Point → Units
xOf (Point point) = point.x
