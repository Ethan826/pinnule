-- | Shapes against which the whole-phrase figure and adverb must clear
-- | (G4a rulings 8 and 11). Every turned word retains its angle allowance.
module Features.Layout.AdverbDescenders
  ( Shape
  , shapesOf
  , shapesAt
  , strokeShape
  , shapesClear
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Maybe (Maybe(..), maybe')
import Data.Traversable (traverse)
import Domain.Contact (apartBy)
import Domain.Extent (CornerPoint)
import Domain.Fragment (Fragment)
import Domain.Geometry (Point(..), Units, fromBigInt)
import Domain.Primitive
  ( Label
  , Primitive(..)
  , directionY
  , rightward
  , slantDirection
  )
import Domain.Slope (cornerPartsPerUnit, modifierDimensions)
import Features.Layout.Failure (LayoutFailure, measured)
import Features.Layout.LineShapes (boxPolygon)
import Features.Layout.Style
  ( Style
  , descendersOf
  , fontOf
  , settingsOf
  , sixteenthOfEm
  , sizeOf
  )
import Features.Layout.TextBox
  ( TextSize
  , angleAllowance
  , levelTextPolygon
  , slantedTextPolygon
  , uprightTextPolygon
  )
import JS.BigInt as BigInt

type Shape = { polygon ∷ Array CornerPoint, allowance ∷ Units }

type Ink = { original ∷ Array CornerPoint, shapes ∷ Array Shape }

lastCornerIndex ∷ Int
lastCornerIndex = 3

strokeShape ∷ Array CornerPoint → Shape
strokeShape polygon = { polygon, allowance: mempty }

shapesOf ∷ Style → Fragment → Either LayoutFailure (Array Shape)
shapesOf style = shapesAt style Nothing

-- | A word on the figure's receiving line contributes its body and each
-- | glyph descender. Unrelated words contribute their whole box.
shapesAt ∷ Style → Maybe Units → Fragment → Either LayoutFailure (Array Shape)
shapesAt style baseline fragment = combined <$> traverse ink labels
  where
  ink = inkOf style baseline fragment.shapes
  labels = Array.mapMaybe labelOf fragment.primitives
  labelOf (LabelPrimitive label) = Just label
  labelOf _ = Nothing
  combined found =
    map strokeShape (Array.filter (notText found) fragment.shapes)
      <> Array.concatMap _.shapes found
  notText found polygon = not (Array.any (_.original >>> (_ == polygon)) found)

shapesClear ∷ Style → Array Shape → Array Shape → Boolean
shapesClear style first second = Array.all clear first
  where
  clear shape = Array.all (clearOf shape) second
  clearOf a b = apartBy (margin <> a.allowance <> b.allowance) a.polygon
    b.polygon
  margin = sixteenthOfEm (settingsOf style)

inkOf
  ∷ Style
  → Maybe Units
  → Array (Array CornerPoint)
  → Label
  → Either LayoutFailure Ink
inkOf style baseline polygons label = do
  size ← maybe' measure pure (knownSize style label polygons)
  if label.direction == rightward && baseline == Just height then
    inkOnLine style label size
  else pure (wholeInk label size)
  where
  Point { y: height } = label.start
  measure _ = measured (sizeOf style label.text)

inkOnLine ∷ Style → Label → TextSize → Either LayoutFailure Ink
inkOnLine style label size = do
  descenders ← measured (descendersOf style label.text)
  pure
    { original: levelTextPolygon size label.start
    , shapes: map strokeShape
        (Array.cons body (map (boxPolygon label.start) descenders))
    }
  where
  body = levelTextPolygon (size { descent = mempty }) label.start

wholeInk ∷ Label → TextSize → Ink
wholeInk label size = { original, shapes: [ { polygon: original, allowance } ] }
  where
  original = polygonOf label size
  allowance =
    if label.direction == rightward then mempty else angleAllowance size

-- | Recover the measured advance from the exact label polygon in the
-- | fragment. No word is measured again in each enclosing phrase.
knownSize ∷ Style → Label → Array (Array CornerPoint) → Maybe TextSize
knownSize style label polygons = Array.find matches polygons >>= sizeFrom style
  label
  where
  font = fontOf style
  shape = polygonOf label
    { advance: mempty, ascent: font.ascent, descent: font.descent }
  startCorner = if rises then lastCornerIndex else 0
  otherEnd
    | rises = 2
    | isUpright label = 1
    | otherwise = lastCornerIndex
  rises = directionY label.direction < 0
  matches polygon =
    Array.index polygon startCorner == Array.index shape startCorner
      && Array.index polygon otherEnd == Array.index shape otherEnd
      && Array.length polygon == Array.length shape

sizeFrom ∷ Style → Label → Array CornerPoint → Maybe TextSize
sizeFrom style label polygon = do
  first ← Array.head polygon
  second ← Array.index polygon advanceIndex
  let
    size =
      { advance: advanceOf label first second
      , ascent: font.ascent
      , descent: font.descent
      }
  if polygonOf label size == polygon then Just size else Nothing
  where
  font = fontOf style
  advanceIndex = if isUpright label then lastCornerIndex else 1

isUpright ∷ Label → Boolean
isUpright label = label.direction /= rightward && label.direction /=
  slantDirection

advanceOf ∷ Label → CornerPoint → CornerPoint → Units
advanceOf label first second = fromBigInt (projection / cornerPartsPerUnit)
  where
  run = second.x - first.x
  fall = second.y - first.y
  slope = modifierDimensions
  projection
    | label.direction == rightward = run
    | label.direction == slantDirection = alongSlope
    | otherwise = fall
  alongSlope =
    (run * BigInt.fromInt slope.run + fall * BigInt.fromInt slope.fall)
      / BigInt.fromInt slope.length

polygonOf ∷ Label → TextSize → Array CornerPoint
polygonOf label size
  | label.direction == rightward = levelTextPolygon size label.start
  | label.direction == slantDirection = slantedTextPolygon size label.start
  | otherwise = uprightTextPolygon label.direction size label.start
