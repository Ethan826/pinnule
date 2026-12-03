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
import Data.Bifunctor (bimap, lmap)
import Data.Either (Either, either)
import Data.Traversable (traverse)
import Data.Variant (Variant)
import Domain.Diagram (Diagram)
import Domain.Geometry (fromInt)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect (Effect)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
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
import Test.Fonts (ebGaramondMetrics, sharedMetrics)
import Test.LayoutFixtures (laidOut)
import Test.Shared (once)
import Test.Spec.Assertions (fail)

-- | The settings at 1600, naming EB Garamond first, built when called.
garamondSettings ∷ Unit → Settings
garamondSettings _ = (settingsAt (fromInt 1600))
  { fontFamily = fontFamilyFor "EB Garamond" }

-- | Runs the check with the metrics and the settings checked against
-- | them, or fails. The reference settings' style is built once per run
-- | and shared (P2-T04e ruling 5); any other settings' style is built for
-- | the check.
withGaramond
  ∷ Settings → (TextMetrics → Style → Aff Unit) → Aff Unit
withGaramond settings check = styledFor settings >>= either fail checked
  where
  checked garamond = check garamond.metrics garamond.style

type Garamond = { metrics ∷ TextMetrics, style ∷ Style }

styledFor ∷ Settings → Aff (Either String Garamond)
styledFor settings
  | settings == garamondSettings unit = liftEffect referenceGaramond
  | otherwise = builtFor settings

-- | The metrics and the settings' style, built for one check.
builtFor ∷ Settings → Aff (Either String Garamond)
builtFor settings = styledWith settings <$> ebGaramondMetrics

-- | The metrics and the reference settings' style, built by the first
-- | check that needs them.
referenceGaramond ∷ Effect (Either String Garamond)
referenceGaramond = once (sharedMetrics <#> referenceStyled)
  where
  referenceStyled metrics = styledWith (garamondSettings unit) metrics

-- | The metrics and the settings' style, or why there are none.
styledWith ∷ Settings → Either String TextMetrics → Either String Garamond
styledWith settings found = found >>= garamondOf
  where
  garamondOf metrics = bimap show (withMetrics metrics) (closed metrics)
  withMetrics metrics style = { metrics, style }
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
