-- | Serializes a drawing to one SVG document. The output is deterministic:
-- | a fixed attribute order, no `id`, no style sheet but the embedded
-- | font's, if one is given (`Format.Svg.FontFace`), and the viewBox is
-- | the drawing's bounds grown by the margin on every side.
-- |
-- | The measurement model is unshaped advances: a word is as wide as the
-- | sum of its code points' advances, with no kerning and no ligatures
-- | (T04 ruling 2). So every label turns both off in an inline `style`
-- | attribute (not a style sheet), and a renderer with the configured font
-- | draws each word at the width layout gave it.
module Format.Svg
  ( module Format.Svg.FontFace
  , Style
  , EmptyViewport
  , InvalidCharacter
  , SvgErrors
  , serialize
  , checkCoverage
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Foldable (foldMap, intercalate, traverse_)
import Data.Maybe (Maybe(..), maybe)
import Data.Variant (Variant, inj)
import Domain.Geometry
  ( Box
  , Offset(..)
  , Point(..)
  , Units
  , boxHeight
  , boxWidth
  , displace
  , minCorner
  , negateUnits
  )
import Domain.FontInstance (FontInstance)
import Domain.Primitive (Drawing, Primitive(..))
import Format.Svg.Character (firstForbidden)
import Format.Svg.Element (Typeface, attribute, elementOf)
import Format.Svg.FontFace (EmbeddedFont, UncoveredCharacter)
import Format.Svg.FontFace as FontFace
import Format.Svg.Number (formatUnits)
import Type.Proxy (Proxy(..))

-- | The font family and instance for every label, the space around the
-- | bounds, and the font to embed, if any (P2-T04c ruling 1).
type Style =
  { fontFamily ∷ String
  , fontInstance ∷ FontInstance
  , margin ∷ Units
  , embeddedFont ∷ Maybe EmbeddedFont
  }

-- | The size of a viewport with no area.
type EmptyViewport = { width ∷ Units, height ∷ Units }

-- | A string holding a character XML 1.0 forbids, and the first such.
type InvalidCharacter = { text ∷ String, character ∷ String }

type SvgErrors r =
  ( emptyViewport ∷ EmptyViewport
  , invalidCharacter ∷ InvalidCharacter
  , uncoveredCharacter ∷ UncoveredCharacter
  | r
  )

-- | The viewBox: its top-left corner and its size.
type Viewport = { origin ∷ Point, width ∷ Units, height ∷ Units }

svgNamespace ∷ String
svgNamespace = "http://www.w3.org/2000/svg"

-- | One SVG document, or why there can be none: a viewport with no area
-- | (an SVG viewBox needs a positive width and height), or a label or the
-- | font family holding a character XML forbids. The primitives are not
-- | checked against the bounds; that is the caller's contract.
serialize ∷ ∀ r. Style → Drawing → Either (Variant (SvgErrors r)) String
serialize style drawing = do
  viewport ← viewportOf style.margin drawing.bounds
  traverse_ checkCharacters (Array.cons style.fontFamily labels)
  traverse_ (checkCoverage labels) style.embeddedFont
  pure (documentOf typeface fontFace viewport drawing.primitives)
  where
  labels = labelTexts drawing.primitives
  typeface =
    { fontFamily: style.fontFamily, fontInstance: style.fontInstance }
  fontFace = foldMap (FontFace.fontFaceElement style.fontInstance.weight)
    style.embeddedFont

-- | Every word's code points covered by the embedded font, or the first
-- | word that holds one it lacks, with that code point. `serialize` checks
-- | the drawing's labels; a caller may check words before they are
-- | measured, so a word the metrics also lack is refused as uncovered.
checkCoverage
  ∷ ∀ r. Array String → EmbeddedFont → Either (Variant (SvgErrors r)) Unit
checkCoverage words font = traverse_ covered words
  where
  covered text = maybe (Right unit) (refuse text)
    (FontFace.firstUncovered font.codePoints text)
  refuse text codePoint = Left (uncoveredCharacter { text, codePoint })

viewportOf
  ∷ ∀ r. Units → Box → Either (Variant (SvgErrors r)) Viewport
viewportOf margin bounds = checkArea (grownBy margin bounds)

-- | The bounds grown by the margin on every side. A negative margin
-- | shrinks them, and may leave a size of zero or less.
grownBy ∷ Units → Box → Viewport
grownBy margin bounds = { origin, width, height }
  where
  bothSides = margin <> margin
  width = boxWidth bounds <> bothSides
  height = boxHeight bounds <> bothSides
  outward = negateUnits margin
  origin = displace (minCorner bounds) (Offset { x: outward, y: outward })

checkArea ∷ ∀ r. Viewport → Either (Variant (SvgErrors r)) Viewport
checkArea viewport
  | hasArea viewport = Right viewport
  | otherwise = Left (emptyViewport viewport)

hasArea ∷ Viewport → Boolean
hasArea viewport = viewport.width > mempty && viewport.height > mempty

sizeOf ∷ Viewport → EmptyViewport
sizeOf viewport = { width: viewport.width, height: viewport.height }

emptyViewport ∷ ∀ r. Viewport → Variant (SvgErrors r)
emptyViewport viewport = inj (Proxy ∷ Proxy "emptyViewport")
  (sizeOf viewport)

invalidCharacter ∷ ∀ r. InvalidCharacter → Variant (SvgErrors r)
invalidCharacter = inj (Proxy ∷ Proxy "invalidCharacter")

labelTexts ∷ Array Primitive → Array String
labelTexts primitives = Array.mapMaybe textOf primitives
  where
  textOf primitive = case primitive of
    LabelPrimitive { text } → Just text
    SegmentPrimitive _ → Nothing
    CornerPrimitive _ → Nothing
    PolylinePrimitive _ → Nothing
    CurvePrimitive _ → Nothing

checkCharacters ∷ ∀ r. String → Either (Variant (SvgErrors r)) Unit
checkCharacters text = maybe (Right unit) refuse (firstForbidden text)
  where
  refuse character = Left (invalidCharacter { text, character })

uncoveredCharacter ∷ ∀ r. UncoveredCharacter → Variant (SvgErrors r)
uncoveredCharacter = inj (Proxy ∷ Proxy "uncoveredCharacter")

-- | The document: the `svg` element's start, the font face if one is
-- | embedded (empty otherwise), then an element per primitive.
documentOf ∷ Typeface → String → Viewport → Array Primitive → String
documentOf typeface fontFace viewport primitives = "<svg"
  <> attribute "xmlns" svgNamespace
  <> attribute "viewBox" (viewBoxOf viewport)
  <> ">\n"
  <> fontFace
  <> foldMap (elementOf typeface) primitives
  <> "</svg>\n"

viewBoxOf ∷ Viewport → String
viewBoxOf viewport = intercalate " " (formatUnits <$> numbers)
  where
  Point origin = viewport.origin
  numbers = [ origin.x, origin.y, viewport.width, viewport.height ]
