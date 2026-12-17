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
  , fixtureSettings
  , laidOut
  , checkedStyle
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Lazy (Lazy, defer, force)
import Data.Maybe (Maybe, maybe)
import Data.Traversable (traverse)
import Data.Variant (Variant)
import Domain.TextMetrics (MeasureErrors)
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
  , slantDirection
  )
import Features.Layout (layout)
import Features.Layout.Failure (PlacementErrors)
import Features.Layout.Style
  ( MarkLength(..)
  , Settings
  , Style
  , StyleErrors
  , mkStyle
  , serifStack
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
  valid ← lmap show (validated analysis)
  traverse (laidOut style) (NonEmptyArray.toArray (diagrams valid))

-- | One diagram drawn with the settings and the fixed metric at 1600.
drawnDiagram ∷ Settings → Diagram → Either String Drawing
drawnDiagram settings diagram = checkedStyle settings >>= draw
  where
  draw style = laidOut style diagram

-- | The diagram laid out, or why it could not be, as text.
laidOut ∷ Style → Diagram → Either String Drawing
laidOut style diagram = lmap show closed
  where
  closed = layout style diagram ∷ Either (Variant LayoutErrors) Drawing

type LayoutErrors = MeasureErrors (PlacementErrors ())

-- | The settings the hand-worked fixtures were worked with: T03's values,
-- | written out, with its text gap of 400, which lifts the fixed metric's
-- | descent of 320 clear of the line, and a hang gap equal to it, so no
-- | fixture coordinate moves (T04b ruling 6). The reference settings put
-- | words on their lines (`Test.Features.LayoutOnTheLine`).
fixtureSettings ∷ Settings
fixtureSettings =
  { fontSize: fromInt 1600
  , fontFamily: serifStack
  , textGap: fromInt 400
  , hangGap: fromInt 400
  , slotGap: fromInt 800
  , wordPadding: fromInt 400
  , subjectDividerRise: FixedLength (fromInt 1325)
  , subjectDividerDrop: FixedLength (fromInt 1325)
  , objectDividerRise: FixedLength (fromInt 1325)
  , complementDividerRise: FixedLength (fromInt 1325)
  , attachmentGap: fromInt 800
  , slantExtension: FixedLength (fromInt 400)
  , possessiveLeg: fromInt 2400
  , bandHeight: fromInt 400
  , margin: fromInt 1000
  , lines:
      { primary: { width: fromInt 150, dashed: false }
      , secondary: { width: fromInt 75, dashed: false }
      , connector: { width: fromInt 75, dashed: true }
      }
  }

-- | The fixtures' style, or why their settings were refused, built on
-- | first use.
referenceStyle ∷ Lazy (Either String Style)
referenceStyle = fixtureStyle

-- | A value built from the reference strokes.
withStrokes ∷ ∀ a. (Strokes → a) → Either String a
withStrokes build = map build strokes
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
  { text
  , start: at x y
  , fontSize: fromInt 1600
  , direction: slantDirection
  }

box ∷ Int → Int → Int → Int → Box
box leastX leastY greatestX greatestY =
  boxOf (at leastX leastY) (at greatestX greatestY)

-- | The style for the settings and the fixed metric at 1600, or why the
-- | settings were refused. The fixtures' settings' style is built once,
-- | by the first test that needs it, and shared (P2-T04e ruling 5).
checkedStyle ∷ Settings → Either String Style
checkedStyle settings
  | settings == fixtureSettings = force fixtureStyle
  | otherwise = lmap show (closedStyle settings)

-- | The fixtures' style, built when first forced.
fixtureStyle ∷ Lazy (Either String Style)
fixtureStyle = defer \_ → lmap show (closedStyle fixtureSettings)

-- | The style for the fixed metric at 1600, its errors in a closed row.
closedStyle ∷ Settings → Either (Variant (StyleErrors ())) Style
closedStyle settings = mkStyle (fixedMetrics 1600) settings

maybeToEither ∷ ∀ a. Maybe a → Either String a
maybeToEither = maybe (Left "a reference stroke was refused") Right
