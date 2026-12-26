-- | Drawing primitives: what layout produces and a format serializes.
-- | Nothing here knows grammar or notation; a stroke is drawn as given.
module Domain.Primitive
  ( Pattern(..)
  , Stroke
  , Direction
  , Segment
  , Corner
  , Polyline
  , Label
  , Curve
  , Primitive(..)
  , Drawing
  , mkStroke
  , strokeWidth
  , strokePattern
  , rightward
  , downward
  , upward
  , slantDirection
  , directionOfSlope
  , mkDirection
  , directionX
  , directionY
  , segmentBounds
  , cornerBounds
  , cornerSegments
  , polylineCorners
  , polylineSegments
  , polylineBounds
  ) where

import Prelude

import Domain.Slope (Slope, dimensions, modifierSlant)

import Data.Maybe (Maybe(..))
import Domain.Geometry (Box, Point, Units, boxOf, grow, halfRoundedUp)

-- | How a stroke is drawn along its length.
data Pattern = Solid | Dashed { on ∷ Units, off ∷ Units }

derive instance Eq Pattern

instance Show Pattern where
  show pattern = case pattern of
    Solid → "Solid"
    Dashed lengths → shownDashes lengths
    where
    shownDashes lengths = "Dashed " <> show lengths

-- | A positive width in units and a pattern. Built by `mkStroke`.
newtype Stroke = Stroke { width ∷ Units, pattern ∷ Pattern }

derive newtype instance Eq Stroke

instance Show Stroke where
  show (Stroke stroke) = "(Stroke " <> show stroke.width <> " "
    <> show stroke.pattern
    <> ")"

-- | A non-zero vector along which a label reads; (1, 0) is horizontal.
-- | Built by `mkDirection`. No arithmetic is done on it.
newtype Direction = Direction { dx ∷ Int, dy ∷ Int }

derive newtype instance Eq Direction

instance Show Direction where
  show (Direction direction) = "(Direction " <> show direction.dx <> " "
    <> show direction.dy
    <> ")"

-- | A straight stroke between two points.
type Segment = { from ∷ Point, to ∷ Point, stroke ∷ Stroke }

-- | Two straight strokes drawn as one line, from `from` to `corner` and
-- | on to `to`, meeting in a mitered join: the outer edges of the two
-- | strokes run on until they meet, so the corner is filled, with no
-- | notch, and nothing reaches past the strokes' own edges. The ends are
-- | butt-capped, as a segment's are. A join whose miter would reach more
-- | than a width from the corner, at an angle under 60 degrees, is drawn
-- | bevelled instead (SVG 1.1, `stroke-miterlimit`, here 2), so the
-- | corner never reaches further.
type Corner = { from ∷ Point, corner ∷ Point, to ∷ Point, stroke ∷ Stroke }

-- | Three strokes in one open path, with two mitered corners and
-- | butt-capped ends, under the same miter limit as Corner.
type Polyline =
  { from ∷ Point
  , firstCorner ∷ Point
  , secondCorner ∷ Point
  , to ∷ Point
  , stroke ∷ Stroke
  }

-- | Text whose baseline starts at `start` and reads along `direction`.
type Label =
  { text ∷ String, start ∷ Point, fontSize ∷ Units, direction ∷ Direction }

-- | A quadratic Bezier stroke from `from` to `to`, drawn toward `control`
-- | (SVG 1.1, path command `Q`), butt-capped and unfilled: an appositive's
-- | large parenthesis (P2-T05b ruling 1). Its bounds, ink box and
-- | envelope are in `Domain.Curve`.
type Curve = { from ∷ Point, control ∷ Point, to ∷ Point, stroke ∷ Stroke }

data Primitive
  = SegmentPrimitive Segment
  | CornerPrimitive Corner
  | PolylinePrimitive Polyline
  | LabelPrimitive Label
  | CurvePrimitive Curve

derive instance Eq Primitive

instance Show Primitive where
  show primitive = case primitive of
    SegmentPrimitive segment → shownWith "SegmentPrimitive" (show segment)
    CornerPrimitive corner → shownWith "CornerPrimitive" (show corner)
    PolylinePrimitive polyline → shownWith "PolylinePrimitive" (show polyline)
    LabelPrimitive label → shownWith "LabelPrimitive" (show label)
    CurvePrimitive curve → shownWith "CurvePrimitive" (show curve)

-- | Primitives with the box the caller says holds them. A label's box
-- | needs text metrics, so the caller supplies the bounds; whether the
-- | primitives lie inside them is the caller's contract.
type Drawing = { bounds ∷ Box, primitives ∷ Array Primitive }

-- | The direction (1, 0), along which horizontal text reads.
rightward ∷ Direction
rightward = directionOf 1 0

-- | The direction (0, 1), down the page.
downward ∷ Direction
downward = directionOf 0 1

-- | The direction (0, -1), up the page.
upward ∷ Direction
upward = directionOf 0 (negate 1)

-- | The reading direction of a modifier's label.
slantDirection ∷ Direction
slantDirection = directionOfSlope modifierSlant

-- | The direction of a label that reads along a layout slope.
directionOfSlope ∷ Slope → Direction
directionOfSlope slope = directionOf run fall
  where
  { run, fall } = dimensions slope

-- | A stroke, or `Nothing` for a width of zero or less.
mkStroke ∷ Units → Pattern → Maybe Stroke
mkStroke width pattern
  | width > mempty = Just (strokeOf width pattern)
  | otherwise = Nothing

strokeWidth ∷ Stroke → Units
strokeWidth (Stroke stroke) = stroke.width

strokePattern ∷ Stroke → Pattern
strokePattern (Stroke stroke) = stroke.pattern

-- | A direction, or `Nothing` for the zero vector.
mkDirection ∷ Int → Int → Maybe Direction
mkDirection dx dy
  | dx == 0 && dy == 0 = Nothing
  | otherwise = Just (directionOf dx dy)

directionX ∷ Direction → Int
directionX (Direction direction) = direction.dx

directionY ∷ Direction → Int
directionY (Direction direction) = direction.dy

-- | The box a segment's stroke covers: the box of its ends grown on every
-- | side by half the stroke width, rounded up. Each corner of a butt-capped
-- | stroke lies half a width from an end, so the box holds the whole stroke
-- | at any angle.
segmentBounds ∷ Segment → Box
segmentBounds segment = grow (halfRoundedUp (strokeWidth segment.stroke))
  (boxOf segment.from segment.to)

-- | The box a corner's strokes cover: those of its two segments and the
-- | box of the corner grown by the stroke's width, which holds the miter,
-- | since the miter limit of 2 keeps its tip within a width of the
-- | corner.
cornerBounds ∷ Corner → Box
cornerBounds corner = segmentBounds parts.first
  <> segmentBounds parts.second
  <> grow (strokeWidth corner.stroke) (boxOf corner.corner corner.corner)
  where
  parts = cornerSegments corner

-- | The corner's two straight strokes, each butt-capped at the corner.
cornerSegments ∷ Corner → { first ∷ Segment, second ∷ Segment }
cornerSegments corner =
  { first: { from: corner.from, to: corner.corner, stroke: corner.stroke }
  , second: { from: corner.corner, to: corner.to, stroke: corner.stroke }
  }

-- | The two turns of the path, each including the common middle leg.
polylineCorners ∷ Polyline → { first ∷ Corner, second ∷ Corner }
polylineCorners path =
  { first:
      { from: path.from
      , corner: path.firstCorner
      , to: path.secondCorner
      , stroke: path.stroke
      }
  , second:
      { from: path.firstCorner
      , corner: path.secondCorner
      , to: path.to
      , stroke: path.stroke
      }
  }

-- | The path's three strokes, in order.
polylineSegments ∷ Polyline → Array Segment
polylineSegments path = [ first.first, first.second, second.second ]
  where
  corners = polylineCorners path
  first = cornerSegments corners.first
  second = cornerSegments corners.second

-- | The stroke bounds including both miters.
polylineBounds ∷ Polyline → Box
polylineBounds path = cornerBounds corners.first <> cornerBounds corners.second
  where
  corners = polylineCorners path

strokeOf ∷ Units → Pattern → Stroke
strokeOf width pattern = Stroke { width, pattern }

directionOf ∷ Int → Int → Direction
directionOf dx dy = Direction { dx, dy }

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
