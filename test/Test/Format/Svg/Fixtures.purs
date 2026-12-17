-- | Drawings, styles and expected outcomes shared by the `Format.Svg` specs.
module Test.Format.Svg.Fixtures
  ( Outcome
  , style
  , header
  , wideBounds
  , render
  , documentOf
  , sampleDash
  , unshaped
  , labelDocumentWith
  , emptyDrawing
  , lineDrawing
  , labelDrawing
  , mixedDrawing
  , laterInvalid
  , emptyViewport
  , invalid
  ) where

import Prelude

import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..), maybe)
import Data.Variant (Variant, inj)
import Domain.FontInstance (defaultInstance)
import Domain.Geometry (Box, Point, boxOf, fromInt)
import Domain.Primitive
  ( Direction
  , Drawing
  , Pattern(..)
  , Primitive(..)
  , Stroke
  , mkDirection
  , mkStroke
  )
import Format.Svg (SvgErrors, Style, serialize)
import Test.Generators (at)
import Type.Proxy (Proxy(..))

type Outcome = Either (Variant (SvgErrors ())) String

style ∷ Style
style =
  { fontFamily: "serif"
  , fontInstance: defaultInstance
  , margin: fromInt 100
  , embeddedFont: Nothing
  }

header ∷ String
header = "<svg xmlns=\"http://www.w3.org/2000/svg\""
  <> " viewBox=\"-0.100 -0.100 1.200 0.700\">\n"

wideBounds ∷ Box
wideBounds = boxOf (at 0 0) (at 1000 500)

render ∷ Style → Maybe Drawing → Maybe Outcome
render chosen drawing = serialize chosen <$> drawing

-- | The document, or a description of why there is none.
documentOf ∷ Maybe Outcome → String
documentOf = maybe "no drawing" (either show identity)

-- | The attribute that turns off kerning, ligatures and automatic optical
-- | sizing in a label, so a renderer draws the unshaped advances layout
-- | measured, at the optical size they were measured at.
unshaped ∷ String
unshaped = " style=\"font-kerning: none; font-variant-ligatures: none;"
  <> " font-feature-settings: &quot;kern&quot; 0, &quot;liga&quot; 0,"
  <> " &quot;clig&quot; 0; font-optical-sizing: none\""

-- | The document holding one horizontal label, as both are printed.
labelDocumentWith ∷ String → String → String
labelDocumentWith fontFamily text = header
  <> "<text x=\"0.100\" y=\"0.200\" font-family=\""
  <> fontFamily
  <> "\" font-size=\"1.200\""
  <> unshaped
  <> ">"
  <> text
  <> "</text>\n</svg>\n"

-- | 0.58 and 0.27 of 1120, rounded up to whole units.
sampleDash ∷ Pattern
sampleDash = Dashed { on: fromInt 650, off: fromInt 303 }

emptyDrawing ∷ Box → Drawing
emptyDrawing bounds = { bounds, primitives: [] }

lineDrawing ∷ Pattern → Maybe Drawing
lineDrawing pattern = drawingOf <$> mkStroke (fromInt 150) pattern
  where
  drawingOf stroke =
    { bounds: wideBounds
    , primitives: [ segmentOf (at 0 250) (at 1000 250) stroke ]
    }

labelDrawing ∷ String → Int → Int → Maybe Drawing
labelDrawing text dx dy = drawingOf <$> mkDirection dx dy
  where
  drawingOf direction =
    { bounds: wideBounds, primitives: [ labelOf text direction ] }

-- | A solid segment, a horizontal label, a dashed segment drawn from the
-- | bottom right, and a label reading downward.
mixedDrawing ∷ Maybe Drawing
mixedDrawing = ado
  solid ← mkStroke (fromInt 150) Solid
  dashed ← mkStroke (fromInt 150) sampleDash
  across ← mkDirection 1 0
  down ← mkDirection 0 1
  in
    { bounds: wideBounds
    , primitives:
        [ segmentOf (at 0 250) (at 1000 250) solid
        , labelOf "first" across
        , segmentOf (at 1000 500) (at 0 0) dashed
        , labelOf "second" down
        ]
    }

-- | A valid label, a segment, then a label holding NUL.
laterInvalid ∷ Maybe Drawing
laterInvalid = ado
  solid ← mkStroke (fromInt 150) Solid
  across ← mkDirection 1 0
  in
    { bounds: wideBounds
    , primitives:
        [ labelOf "fine" across
        , segmentOf (at 0 250) (at 1000 250) solid
        , labelOf "b\x0" across
        ]
    }

segmentOf ∷ Point → Point → Stroke → Primitive
segmentOf from to stroke = SegmentPrimitive { from, to, stroke }

labelOf ∷ String → Direction → Primitive
labelOf text direction = LabelPrimitive
  { text, start: at 100 200, fontSize: fromInt 1200, direction }

emptyViewport ∷ Int → Int → Outcome
emptyViewport width height = Left
  ( inj (Proxy ∷ Proxy "emptyViewport")
      { width: fromInt width, height: fromInt height }
  )

invalid ∷ String → String → Outcome
invalid text character = Left
  (inj (Proxy ∷ Proxy "invalidCharacter") { text, character })
