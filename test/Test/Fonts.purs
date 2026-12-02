-- | The committed EB Garamond metrics, read and decoded the way the
-- | command line reads them.
module Test.Fonts (ebGaramond, ebGaramondMetrics) where

import Prelude

import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Maybe (maybe)
import Data.Variant (Variant)
import Domain.Font (FontTable, fontMetrics)
import Domain.Geometry (fromInt)
import Domain.TextMetrics (TextMetrics, mkLength)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Format.Metrics (MetricsErrors, decodeMetrics)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)

ebGaramondPath ∷ String
ebGaramondPath = "assets/fonts/eb-garamond/metrics.json"

-- | The decoded table, or why it could not be decoded.
ebGaramond ∷ Aff (Either String FontTable)
ebGaramond = decodedFrom <$> liftEffect (readTextFile UTF8 ebGaramondPath)

-- | The capability at 1600 units.
ebGaramondMetrics ∷ Aff (Either String TextMetrics)
ebGaramondMetrics = (_ >>= sized) <$> ebGaramond
  where
  sized table = maybe (Left "1600 refused") (Right <<< fontMetrics table)
    (mkLength (fromInt 1600))

decodedFrom ∷ String → Either String FontTable
decodedFrom text = lmap show closed
  where
  closed = decodeMetrics text ∷ Either (Variant (MetricsErrors ())) FontTable
