-- | A checked style: the settings (`Features.Layout.Settings`), the
-- | mapping from a line's role to its stroke (T03 ruling 2), and the text
-- | metrics for the style's font size (ruling 3). `mkStyle` checks the
-- | settings once (`Features.Layout.StyleChecks`); layout takes the
-- | checked `Style`, so the relations it relies on hold whatever the
-- | metrics it measures with.
module Features.Layout.Style
  ( module Features.Layout.Settings
  , Style
  , StyleErrors
  , mkStyle
  , settingsOf
  , sizeOf
  , descendersOf
  , fontOf
  , strokeFor
  , heaviestStroke
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), either, note)
import Data.Maybe (Maybe(..))
import Data.Variant (Variant, inj)
import Domain.Diagram (Role(..))
import Domain.Geometry (Units)
import Domain.Primitive (Stroke, mkStroke, strokeWidth)
import Domain.TextMetrics
  ( DescenderBox
  , TextMetrics
  , Unmeasurable
  , lengthUnits
  )
import Features.Layout.Settings
  ( Line
  , Settings
  , StyleFailure(..)
  , fontFamilyFor
  , referenceFontSize
  , serifStack
  , settingsAt
  , sixteenthOfEm
  )
import Features.Layout.StyleChecks (lengthFailures, relationFailures)
import Type.Proxy (Proxy(..))

-- | Settings in range and meeting the relations for the metrics, with a
-- | stroke for each role. Built by `mkStyle`.
newtype Style = Style
  { settings ∷ Settings
  , metrics ∷ TextMetrics
  , strokes ∷ { primary ∷ Stroke, secondary ∷ Stroke, connector ∷ Stroke }
  }

type StyleErrors r = (invalidStyle ∷ NonEmptyArray StyleFailure | r)

-- | The style, or every failure: lengths in field order, then the lines,
-- | and the relations. The metrics need no check of their own: each
-- | measure is a `Length`, never negative (T03 round 4, F5).
mkStyle ∷ ∀ r. TextMetrics → Settings → Either (Variant (StyleErrors r)) Style
mkStyle metrics settings = case NonEmptyArray.fromArray failures of
  Just every → Left (invalidStyle every)
  Nothing → lmap refuse checked
  where
  failures = lengthFailures settings
    <> Array.mapMaybe failureOf [ primary, secondary, connector ]
    <> relationFailures settings
  failureOf = either Just (const Nothing)
  primary = lineStroke "primary" settings.lines.primary
  secondary = lineStroke "secondary" settings.lines.secondary
  connector = lineStroke "connector" settings.lines.connector
  checked = styleOf settings metrics <$> primary <*> secondary <*> connector
  refuse failure = invalidStyle (NonEmptyArray.singleton failure)

settingsOf ∷ Style → Settings
settingsOf (Style style) = style.settings

-- | A text's advance and its font's ascent and descent, in units, or the
-- | character the font cannot measure.
sizeOf
  ∷ Style
  → String
  → Either Unmeasurable { advance ∷ Units, ascent ∷ Units, descent ∷ Units }
sizeOf style text = sizeWith <$> (metricsOf style).advance text
  where
  font = fontOf style
  sizeWith advance =
    { advance: lengthUnits advance, ascent: font.ascent, descent: font.descent }

-- | A text's descender boxes (P2-T04d ruling 1), or the character the
-- | font cannot measure.
descendersOf ∷ Style → String → Either Unmeasurable (Array DescenderBox)
descendersOf style text = (metricsOf style).descenders text

-- | The font's rise above and fall below a baseline, whatever the text.
fontOf ∷ Style → { ascent ∷ Units, descent ∷ Units }
fontOf style =
  { ascent: lengthUnits (metricsOf style).ascent
  , descent: lengthUnits (metricsOf style).descent
  }

strokeFor ∷ Style → Role → Stroke
strokeFor (Style style) role = case role of
  Primary → style.strokes.primary
  Secondary → style.strokes.secondary
  Connector → style.strokes.connector

-- | The widest of the style's strokes, whatever role draws it: what a
-- | margin from a line of unknown role must clear (owner ruling R2 (a)).
heaviestStroke ∷ Style → Stroke
heaviestStroke (Style style) =
  heavier style.strokes.primary
    (heavier style.strokes.secondary style.strokes.connector)

-- | The wider of two strokes, the first if they are as wide.
heavier ∷ Stroke → Stroke → Stroke
heavier first second
  | strokeWidth second > strokeWidth first = second
  | otherwise = first

invalidStyle ∷ ∀ r. NonEmptyArray StyleFailure → Variant (StyleErrors r)
invalidStyle = inj (Proxy ∷ Proxy "invalidStyle")

lineStroke ∷ String → Line → Either StyleFailure Stroke
lineStroke role line = note (NotPositive role)
  (mkStroke line.width line.pattern)

metricsOf ∷ Style → TextMetrics
metricsOf (Style style) = style.metrics

styleOf ∷ Settings → TextMetrics → Stroke → Stroke → Stroke → Style
styleOf settings metrics primary secondary connector = Style
  { settings, metrics, strokes: { primary, secondary, connector } }
