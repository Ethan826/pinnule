-- | The fixed metric inked below the base for the generated joined
-- | modifiers (G4b): "g" and "y", which the generators write
-- | (`Test.LayoutGenerators`) and which the forced conjunction "yet"
-- | holds, reach 500 below the base, past the font's descent of 320, as
-- | EB Garamond's do; and the style at the fixtures' settings.
module Test.CoordinatedInk
  ( inkedMetrics
  , inkedStyle
  ) where

import Prelude

import Data.Bifunctor (lmap)
import Data.Either (Either)
import Data.Tuple (Tuple(..))
import Data.Variant (Variant)
import Domain.TextMetrics (TextMetrics)
import Features.Layout.Style (Style, StyleErrors, mkStyle)
import Test.LayoutFixtures (fixtureSettings)
import Test.Metrics (descendingMetrics)

inkedMetrics ∷ TextMetrics
inkedMetrics = descendingMetrics
  [ Tuple "g" { left: 0, right: 960, depth: 500 }
  , Tuple "y" { left: -200, right: 900, depth: 500 }
  ]

-- | The inked metric's style at the fixtures' settings, or why there is
-- | none, made when a check asks for it.
inkedStyle ∷ Unit → Either String Style
inkedStyle _ = lmap show closed
  where
  closed = mkStyle inkedMetrics fixtureSettings ∷ Either Refusal Style

type Refusal = Variant (StyleErrors ())
