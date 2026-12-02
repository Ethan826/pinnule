-- | Layout with EB Garamond's committed metrics at 1600 units: the
-- | reference settings, a style checked against the metrics, and an
-- | analysis or diagram drawn with it.
module Test.GaramondLayout
  ( garamondSettings
  , withGaramond
  , drawnWith
  , drawnAll
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either)
import Data.Traversable (traverse)
import Data.Variant (Variant)
import Domain.Diagram (Diagram)
import Domain.Geometry (fromInt)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect.Aff (Aff)
import Features.Layout.Style
  ( Settings
  , Style
  , StyleErrors
  , fontFamilyFor
  , mkStyle
  , settingsAt
  )
import Features.Notation (diagrams)
import Test.Analyses (validated)
import Test.Fonts (ebGaramondMetrics)
import Test.LayoutFixtures (laidOut)
import Test.Spec.Assertions (fail)

-- | The settings at 1600, naming EB Garamond first.
garamondSettings ∷ Settings
garamondSettings = (settingsAt (fromInt 1600))
  { fontFamily = fontFamilyFor "EB Garamond" }

-- | Runs the check with the metrics and the settings checked against
-- | them, or fails.
withGaramond
  ∷ Settings → (TextMetrics → Style → Aff Unit) → Aff Unit
withGaramond settings check = ebGaramondMetrics >>= either fail styled
  where
  styled metrics = either (fail <<< show) (check metrics) (closed metrics)
  closed metrics =
    mkStyle metrics settings ∷ Either (Variant (StyleErrors ())) Style

-- | One diagram drawn with the style.
drawnWith ∷ Style → Diagram → Either String Drawing
drawnWith = laidOut

-- | Each alternative of the analysis drawn with the style.
drawnAll ∷ Style → Analysis → Either String (Array Drawing)
drawnAll style analysis = do
  valid ← lmap show (validated analysis)
  traverse (laidOut style) (NonEmptyArray.toArray (diagrams valid))
