-- | One SVG element per primitive, with a fixed attribute order and every
-- | attribute value in double quotes.
module Format.Svg.Element (elementOf, attribute) where

import Prelude

import Data.String as String
import Domain.Geometry (Point(..))
import Domain.Primitive
  ( Direction
  , Label
  , Pattern(..)
  , Primitive(..)
  , Segment
  , directionX
  , directionY
  , strokePattern
  , strokeWidth
  )
import Format.Svg.Number (formatDegrees, formatUnits)

strokeColor ∷ String
strokeColor = "black"

-- | The element for a primitive; labels take the style's font family.
elementOf ∷ String → Primitive → String
elementOf fontFamily primitive = case primitive of
  SegmentPrimitive segment → lineElement segment
  LabelPrimitive label → textElement fontFamily label

-- | ` name="value"`, the value written as given.
attribute ∷ String → String → String
attribute name value = " " <> name <> "=\"" <> value <> "\""

lineElement ∷ Segment → String
lineElement segment = "<line"
  <> attribute "x1" (formatUnits from.x)
  <> attribute "y1" (formatUnits from.y)
  <> attribute "x2" (formatUnits to.x)
  <> attribute "y2" (formatUnits to.y)
  <> attribute "stroke" strokeColor
  <> attribute "stroke-width" width
  <> dashOf (strokePattern segment.stroke) width
  <> "/>\n"
  where
  Point from = segment.from
  Point to = segment.to
  width = formatUnits (strokeWidth segment.stroke)

-- | A dotted stroke's dash and gap are each its width.
dashOf ∷ Pattern → String → String
dashOf pattern width = case pattern of
  Solid → ""
  Dotted → attribute "stroke-dasharray" (dashAndGap width)

dashAndGap ∷ String → String
dashAndGap width = width <> " " <> width

textElement ∷ String → Label → String
textElement fontFamily label = "<text"
  <> attribute "x" (formatUnits start.x)
  <> attribute "y" (formatUnits start.y)
  <> rotationOf label
  <> attribute "font-family" (escapeAttribute fontFamily)
  <> attribute "font-size" (formatUnits label.fontSize)
  <> ">"
  <> escapeText label.text
  <> "</text>\n"
  where
  Point start = label.start

-- | A rotation about the baseline start, for any direction but (1, 0).
rotationOf ∷ Label → String
rotationOf label
  | isHorizontal label.direction = ""
  | otherwise = attribute "transform" (rotation label)

isHorizontal ∷ Direction → Boolean
isHorizontal direction = directionX direction == 1
  && directionY direction == 0

rotation ∷ Label → String
rotation label = "rotate(" <> formatDegrees label.direction <> " "
  <> formatUnits start.x
  <> " "
  <> formatUnits start.y
  <> ")"
  where
  Point start = label.start

-- | Element content as a parser reads it back: markup escaped, and a
-- | carriage return written as a reference, since a parser turns a bare
-- | one into a line feed. Tab and line feed survive in content as they are.
escapeText ∷ String → String
escapeText text = replace "\r" "&#13;" (escapeMarkup text)

-- | An attribute value as a parser reads it back: markup escaped, and tab,
-- | line feed and carriage return written as references, since a parser
-- | turns each bare one into a space (XML 1.0, "Attribute-Value
-- | Normalization").
escapeAttribute ∷ String → String
escapeAttribute value = replace "\t" "&#9;" (replace "\n" "&#10;" returns)
  where
  returns = replace "\r" "&#13;" (escapeMarkup value)

-- | `&`, `<`, `>` and `"` escaped, `&` first so no reference is escaped
-- | twice.
escapeMarkup ∷ String → String
escapeMarkup text = replace "\"" "&quot;" (replace ">" "&gt;" lessEscaped)
  where
  ampersandEscaped = replace "&" "&amp;" text
  lessEscaped = replace "<" "&lt;" ampersandEscaped

replace ∷ String → String → String → String
replace from to =
  String.replaceAll (String.Pattern from) (String.Replacement to)
