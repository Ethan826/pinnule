-- | The committed EB Garamond font, its metrics and its descenders read
-- | and decoded the way the command line reads them (P2-T04d ruling 2),
-- | once per run and shared by every test that uses them (P2-T04e ruling
-- | 5).
module Test.Fonts (ebGaramond, ebGaramondMetrics, sharedMetrics) where

import Prelude

import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Maybe (maybe)
import Data.Variant (Variant)
import Domain.Font (FontTable, fontMetrics)
import Domain.Geometry (fromInt)
import Domain.TextMetrics (TextMetrics, mkLength)
import Effect (Effect)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Format.Font (DescendersErrors, decodeFont)
import Format.Metrics (MetricsErrors)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)
import Test.Shared (once)

metricsPath ∷ String
metricsPath = "assets/fonts/eb-garamond/metrics.json"

descendersPath ∷ String
descendersPath = "assets/fonts/eb-garamond/descenders.json"

-- | The decoded table, or why it could not be decoded.
ebGaramond ∷ Aff (Either String FontTable)
ebGaramond = liftEffect sharedTable

-- | The capability at 1600 units.
ebGaramondMetrics ∷ Aff (Either String TextMetrics)
ebGaramondMetrics = liftEffect sharedMetrics

-- | The table, read and decoded by the first test that needs it.
sharedTable ∷ Effect (Either String FontTable)
sharedTable = once (decodedFrom <$> texts)
  where
  texts = ado
    metrics ← readTextFile UTF8 metricsPath
    descenders ← readTextFile UTF8 descendersPath
    in { metrics, descenders }

-- | The capability, built by the first test that needs it.
sharedMetrics ∷ Effect (Either String TextMetrics)
sharedMetrics = once ((_ >>= sized) <$> sharedTable)
  where
  sized table = maybe (Left "1600 refused") (Right <<< fontMetrics table)
    (mkLength (fromInt 1600))

decodedFrom
  ∷ { metrics ∷ String, descenders ∷ String } → Either String FontTable
decodedFrom texts = lmap show closed
  where
  closed =
    decodeFont texts
      ∷ Either (Variant (MetricsErrors (DescendersErrors ()))) FontTable
