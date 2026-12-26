-- | One SVG element per primitive, with a fixed attribute order and every
-- | attribute value in double quotes.
module Format.Svg.Element (Typeface, elementOf, attribute) where

import Prelude

import Data.Foldable (intercalate)
import Data.Map (Map)
import Data.Map as Map
import Data.Maybe (Maybe, maybe)
import Data.String as String
import Data.Tuple (Tuple(..))
import Domain.FontInstance
  ( AxisTag
  , AxisValue
  , FontInstance
  , FontWeight
  , axisTagText
  , axisValueText
  , weightText
  )
import Domain.Geometry (Point(..))
import Domain.Primitive
  ( Corner
  , Curve
  , Direction
  , Label
  , Pattern(..)
  , Polyline
  , Stroke
  , Primitive(..)
  , Segment
  , directionX
  , directionY
  , strokePattern
  , strokeWidth
  )
import Format.Svg.Number (formatDegrees, formatUnits)

-- | The font family a label names, and the instance it was measured at.
type Typeface = { fontFamily ∷ String, fontInstance ∷ FontInstance }

strokeColor ∷ String
strokeColor = "black"

-- | Kerning and ligatures off, each by its property and by its OpenType
-- | feature, so a renderer draws each code point at its own advance, as
-- | layout measured it (T04 ruling 2); and automatic optical sizing off
-- | (T04 round 4, F14), so a renderer keeps the optical size the font was
-- | measured at rather than choosing one from the font size. An `opsz`
-- | the instance pins is set with the other axes. Written unescaped; the
-- | attribute escapes it.
unshapedText ∷ String
unshapedText = "font-kerning: none; font-variant-ligatures: none;"
  <> " font-feature-settings: \"kern\" 0, \"liga\" 0, \"clig\" 0;"
  <> " font-optical-sizing: none"

-- | The element for a primitive; labels take the style's typeface.
elementOf ∷ Typeface → Primitive → String
elementOf typeface primitive = case primitive of
  SegmentPrimitive segment → lineElement segment
  CornerPrimitive corner → cornerElement corner
  PolylinePrimitive path → polylineOf path
  LabelPrimitive label → textElement typeface label
  CurvePrimitive curve → pathElement curve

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
  <> dashOf (strokePattern segment.stroke)
  <> "/>\n"
  where
  Point from = segment.from
  Point to = segment.to
  width = formatUnits (strokeWidth segment.stroke)

-- | A corner as one open polyline through its three points, unfilled,
-- | its join mitered up to the miter limit of 2 (`Domain.Primitive`,
-- | `Corner`); its ends are butt-capped by default.
cornerElement ∷ Corner → String
cornerElement corner = polylineElement corner.stroke
  [ corner.from, corner.corner, corner.to ]

polylineOf ∷ Polyline → String
polylineOf path = polylineElement path.stroke
  [ path.from, path.firstCorner, path.secondCorner, path.to ]

polylineElement ∷ Stroke → Array Point → String
polylineElement stroke points = "<polyline"
  <> attribute "points" (pointsOf points)
  <> attribute "fill" "none"
  <> attribute "stroke" strokeColor
  <> attribute "stroke-width" width
  <> attribute "stroke-linejoin" "miter"
  <> attribute "stroke-miterlimit" "2"
  <> dashOf (strokePattern stroke)
  <> "/>\n"
  where
  width = formatUnits (strokeWidth stroke)

-- | A quadratic curve as one unfilled path, a move to its start and a
-- | quadratic Bezier through its control point to its end (SVG 1.1,
-- | 8.3.6, `Q`); its ends are butt-capped by default.
pathElement ∷ Curve → String
pathElement curve = "<path"
  <> attribute "d"
    ( "M " <> pointText curve.from <> " Q "
        <> pointText curve.control
        <> " "
        <> pointText curve.to
    )
  <> attribute "fill" "none"
  <> attribute "stroke" strokeColor
  <> attribute "stroke-width" width
  <> dashOf (strokePattern curve.stroke)
  <> "/>\n"
  where
  width = formatUnits (strokeWidth curve.stroke)
  pointText (Point point) = formatUnits point.x <> " " <> formatUnits point.y

-- | Each point as `x,y`, separated by spaces.
pointsOf ∷ Array Point → String
pointsOf points = intercalate " " (map pointText points)
  where
  pointText (Point point) = formatUnits point.x <> "," <> formatUnits point.y

-- | The dash and gap, in that order, as carried by the stroke.
dashOf ∷ Pattern → String
dashOf pattern = case pattern of
  Solid → ""
  Dashed lengths → dashArray lengths
  where
  dashArray lengths = attribute "stroke-dasharray"
    (formatUnits lengths.on <> " " <> formatUnits lengths.off)

textElement ∷ Typeface → Label → String
textElement typeface label = "<text"
  <> attribute "x" (formatUnits start.x)
  <> attribute "y" (formatUnits start.y)
  <> rotationOf label
  <> attribute "font-family" (escapeAttribute typeface.fontFamily)
  <> attribute "font-size" (formatUnits label.fontSize)
  <> weightOf typeface.fontInstance.weight
  <> attribute "style" (escapeAttribute (styleOf typeface.fontInstance))
  <> ">"
  <> escapeText label.text
  <> "</text>\n"
  where
  Point start = label.start

-- | The weight the font was measured at, if its instance names one.
weightOf ∷ Maybe FontWeight → String
weightOf = maybe "" (attribute "font-weight" <<< weightText)

-- | The shaping settings, then every other axis of the instance, if any,
-- | in tag order (CSS Fonts Level 4, `font-variation-settings`).
styleOf ∷ FontInstance → String
styleOf fontInstance = unshapedText <> variationsOf fontInstance.axes

-- | Nothing for no axes; otherwise their settings.
variationsOf ∷ Map AxisTag AxisValue → String
variationsOf axes
  | Map.isEmpty axes = ""
  | otherwise = variationSettings axes

-- | `; font-variation-settings: ` and each axis, its tag in quotation
-- | marks, then its value as decoded.
variationSettings ∷ Map AxisTag AxisValue → String
variationSettings axes = "; font-variation-settings: " <> settingsOf axes

settingsOf ∷ Map AxisTag AxisValue → String
settingsOf axes = intercalate ", " (axisSetting <$> ordered)
  where
  ordered = Map.toUnfoldable axes ∷ Array (Tuple AxisTag AxisValue)
  axisSetting (Tuple tag value) =
    "\"" <> axisTagText tag <> "\" " <> axisValueText value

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
