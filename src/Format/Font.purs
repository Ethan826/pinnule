-- | A configured font decoded from its two tables (P2-T04d ruling 2):
-- | `metrics.json` and `descenders.json`, each decoded and then checked
-- | as a pair. The two must name the same id, units per em, font hash and
-- | instance, and every code point with a descender record must have an
-- | advance. A table that cannot be decoded, or a pair that disagrees, is
-- | a failure; no font is built from the metrics alone.
module Format.Font
  ( FontTexts
  , DescendersFailure(..)
  , DescendersErrors
  , decodeFont
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Map as Map
import Data.Maybe (Maybe(..), maybe)
import Data.Tuple (fst)
import Data.Variant (Variant, inj)
import Domain.Font (FontTable, fontTable)
import Domain.TextMetrics (positiveCount)
import Format.Descenders (DescenderTable, decodeDescenders)
import Format.Json (DecodeFailure)
import Format.Metrics (MetricsErrors, MetricsTable, decodeMetrics)
import Type.Proxy (Proxy(..))

-- | The text of each table.
type FontTexts = { metrics ∷ String, descenders ∷ String }

-- | Why `descenders.json` cannot be used: it does not decode, or it
-- | disagrees with `metrics.json`, each disagreement said in a line.
data DescendersFailure
  = UndecodableDescenders (NonEmptyArray DecodeFailure)
  | MismatchedDescenders (NonEmptyArray String)

derive instance Eq DescendersFailure

instance Show DescendersFailure where
  show failure = case failure of
    UndecodableDescenders failures →
      shownWith "UndecodableDescenders" (show failures)
    MismatchedDescenders lines → shownWith "MismatchedDescenders" (show lines)

type DescendersErrors r = (unusableDescenders ∷ DescendersFailure | r)

-- | The font, or why its tables cannot make one: the metrics' failures
-- | first, then the descenders'.
decodeFont
  ∷ ∀ r
  . FontTexts
  → Either (Variant (MetricsErrors (DescendersErrors r))) FontTable
decodeFont texts = do
  metrics ← decodeMetrics texts.metrics
  descenders ← lmap undecodable (decodeDescenders texts.descenders)
  maybe (Right (fontOf metrics descenders)) mismatched
    (NonEmptyArray.fromArray (disagreements metrics descenders))
  where
  undecodable failures = unusable (UndecodableDescenders failures)
  mismatched lines = Left (unusable (MismatchedDescenders lines))

unusable ∷ ∀ r. DescendersFailure → Variant (DescendersErrors r)
unusable = inj (Proxy ∷ Proxy "unusableDescenders")

-- | The font the two tables describe.
fontOf ∷ MetricsTable → DescenderTable → FontTable
fontOf metrics descenders = fontTable
  { family: metrics.family
  , unitsPerEm: metrics.unitsPerEm
  , ascender: metrics.ascender
  , tallLetter: metrics.tallLetter
  , descender: metrics.descender
  , advances: metrics.advances
  , descenders: descenders.descenders
  , fontInstance: metrics.fontInstance
  }

-- | Each way the descenders disagree with the metrics, in a line.
disagreements ∷ MetricsTable → DescenderTable → Array String
disagreements metrics descenders =
  Array.catMaybes
    [ differing "id" (maybe "none" show metrics.id) (show descenders.id)
    , differing "unitsPerEm" (show (positiveCount metrics.unitsPerEm))
        (show (positiveCount descenders.unitsPerEm))
    , differing "builtFrom.font" (show metrics.font) (show descenders.font)
    , differing "builtFrom.instance" (show metrics.fontInstance)
        (show descenders.fontInstance)
    ]
    <> map withoutAdvance (Array.filter unmeasured codePoints)
  where
  codePoints = map fst descenders.descenders
  advances = Map.fromFoldable metrics.advances
  unmeasured codePoint = not (Map.member codePoint advances)

-- | A line naming the field and both values, written as `show` writes
-- | them, where they differ. `show` writes an instance's coordinates in
-- | full, so two instances are written alike only when they are equal.
differing ∷ String → String → String → Maybe String
differing name inMetrics inDescenders
  | inMetrics == inDescenders = Nothing
  | otherwise = Just (mismatchLine name inMetrics inDescenders)

mismatchLine ∷ String → String → String → String
mismatchLine name inMetrics inDescenders = name <> " is " <> inDescenders
  <> ", but metrics.json's is "
  <> inMetrics

withoutAdvance ∷ Int → String
withoutAdvance codePoint =
  "code point " <> show codePoint <> " has no advance in metrics.json"

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
