-- | Helpers for the layout specs: drawing an analysis with the fixed
-- | metric, and building expected primitives from whole numbers.
module Test.LayoutFixtures
  ( Strokes
  , drawn
  , drawnDiagram
  , withStrokes
  , line
  , level
  , slanted
  , box
  , referenceStyle
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Maybe (Maybe, maybe)
import Data.Variant (Variant)
import Domain.Diagram (Diagram)
import Domain.Geometry (Box, boxOf, fromInt)
import Domain.Grammar (Analysis)
import Domain.Primitive
  ( Drawing
  , Pattern(..)
  , Primitive(..)
  , Stroke
  , mkStroke
  , rightward
  , threeFour
  )
import Features.Layout (layout)
import Features.Layout.Style
  ( Settings
  , Style
  , StyleErrors
  , mkStyle
  , referenceSettings
  )
import Features.Notation (diagrams)
import Test.Analyses (validated)
import Test.Generators (at)
import Test.Metrics (fixedMetrics)

-- | The reference strokes: heavy for `Primary`, light for `Secondary`.
type Strokes = { heavy ∷ Stroke, light ∷ Stroke }

-- | Each alternative of an analysis drawn with the settings and the fixed
-- | metric at the settings' font size of 1600, or why it could not be.
drawn ∷ Settings → Analysis → Either String (Array Drawing)
drawn settings analysis = do
  style ← checkedStyle settings
  valid ← either (Left <<< show) Right (validated analysis)
  pure (NonEmptyArray.toArray (layout style <$> diagrams valid))

-- | One diagram drawn with the settings and the fixed metric at 1600.
drawnDiagram ∷ Settings → Diagram → Either String Drawing
drawnDiagram settings diagram = draw <$> checkedStyle settings
  where
  draw style = layout style diagram

-- | The reference style, or why the reference settings were refused.
referenceStyle ∷ Either String Style
referenceStyle = checkedStyle referenceSettings

-- | A value built from the reference strokes.
withStrokes ∷ ∀ a. (Strokes → a) → Either String a
withStrokes build = either Left (Right <<< build) strokes
  where
  strokes = maybeToEither ado
    heavy ← mkStroke (fromInt 150) Solid
    light ← mkStroke (fromInt 75) Solid
    in { heavy, light }

line ∷ Stroke → Int → Int → Int → Int → Primitive
line stroke fromX fromY toX toY = SegmentPrimitive
  { from: at fromX fromY, to: at toX toY, stroke }

-- | A horizontal label at the reference font size.
level ∷ String → Int → Int → Primitive
level text x y = LabelPrimitive
  { text, start: at x y, fontSize: fromInt 1600, direction: rightward }

-- | A label along (3, 4) at the reference font size.
slanted ∷ String → Int → Int → Primitive
slanted text x y = LabelPrimitive
  { text, start: at x y, fontSize: fromInt 1600, direction: threeFour }

box ∷ Int → Int → Int → Int → Box
box leastX leastY greatestX greatestY =
  boxOf (at leastX leastY) (at greatestX greatestY)

checkedStyle ∷ Settings → Either String Style
checkedStyle settings = either (Left <<< show) Right (closedStyle settings)

-- | The style for the fixed metric at 1600, its errors in a closed row.
closedStyle ∷ Settings → Either (Variant (StyleErrors ())) Style
closedStyle = mkStyle (fixedMetrics 1600)

maybeToEither ∷ ∀ a. Maybe a → Either String a
maybeToEither = maybe (Left "a reference stroke was refused") Right
