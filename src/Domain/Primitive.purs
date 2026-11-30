-- | Drawing primitives: what layout produces and a format serializes.
-- | Nothing here knows grammar or notation; a stroke is drawn as given.
module Domain.Primitive
  ( Pattern(..)
  , Stroke
  , Direction
  , Segment
  , Label
  , Primitive(..)
  , Drawing
  , mkStroke
  , strokeWidth
  , strokePattern
  , mkDirection
  , directionX
  , directionY
  , segmentBounds
  ) where

import Prelude

import Data.Maybe (Maybe(..))
import Domain.Geometry (Box, Point, Units, boxOf, grow, halfRoundedUp)

-- | How a stroke is drawn along its length.
data Pattern = Solid | Dotted

derive instance Eq Pattern

instance Show Pattern where
  show pattern = case pattern of
    Solid → "Solid"
    Dotted → "Dotted"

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

-- | Text whose baseline starts at `start` and reads along `direction`.
type Label =
  { text ∷ String, start ∷ Point, fontSize ∷ Units, direction ∷ Direction }

data Primitive = SegmentPrimitive Segment | LabelPrimitive Label

derive instance Eq Primitive

-- | Primitives with the box the caller says holds them. A label's box
-- | needs text metrics, so the caller supplies the bounds; whether the
-- | primitives lie inside them is the caller's contract.
type Drawing = { bounds ∷ Box, primitives ∷ Array Primitive }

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

strokeOf ∷ Units → Pattern → Stroke
strokeOf width pattern = Stroke { width, pattern }

directionOf ∷ Int → Int → Direction
directionOf dx dy = Direction { dx, dy }
