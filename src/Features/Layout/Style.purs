-- | Every constant layout uses, in one record (T03 ruling 7, amended by
-- | R1 and R3), the mapping from a line's role to its stroke (ruling 2),
-- | and the text metrics for the style's font size (ruling 3). Lengths
-- | are in units, a hundredth of an SVG user unit. `mkStyle` checks the
-- | settings against the metrics once; layout takes the checked `Style`,
-- | so the relations it relies on hold for the metrics it measures with.
module Features.Layout.Style
  ( Settings
  , Line
  , Style
  , StyleFailure(..)
  , StyleErrors
  , referenceSettings
  , mkStyle
  , settingsOf
  , sizeOf
  , strokeFor
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either, note)
import Data.Maybe (Maybe(..))
import Data.Variant (Variant, inj)
import Domain.Diagram (Role(..))
import Domain.Geometry (Units, fromInt)
import Domain.Primitive (Pattern(..), Stroke, mkStroke)
import Domain.TextMetrics (TextMetrics, lengthUnits)
import Type.Proxy (Proxy(..))

-- | The constants of layout. `textGap` is the space between a line and
-- | the baseline of the text written on it; `wordPadding` lies at each end
-- | of a slot's words; `attachmentGap` is the least distance between two
-- | slants' attachment points; `slantExtension` is how far a slant runs
-- | past the end of its word; `bandHeight` is the height of the bands in
-- | which a slot's extent is measured (R3). `margin` is for the SVG
-- | writer.
type Settings =
  { fontSize ∷ Units
  , fontFamily ∷ String
  , textGap ∷ Units
  , slotGap ∷ Units
  , wordPadding ∷ Units
  , subjectDividerRise ∷ Units
  , subjectDividerDrop ∷ Units
  , objectDividerRise ∷ Units
  , attachmentGap ∷ Units
  , slantExtension ∷ Units
  , bandHeight ∷ Units
  , margin ∷ Units
  , lines ∷ { primary ∷ Line, secondary ∷ Line, connector ∷ Line }
  }

-- | How a line of one role is drawn.
type Line = { width ∷ Units, pattern ∷ Pattern }

-- | Settings in range and meeting the relations below for the metrics,
-- | with a stroke for each role. Built by `mkStyle`.
newtype Style = Style
  { settings ∷ Settings
  , metrics ∷ TextMetrics
  , strokes ∷ { primary ∷ Stroke, secondary ∷ Stroke, connector ∷ Stroke }
  }

-- | A setting out of range, named by its field (a line by its role), or
-- | a relation between settings and metrics that does not hold, named by
-- | the relation.
data StyleFailure = NotPositive String | Negative String | Unmet String

derive instance Eq StyleFailure

instance Show StyleFailure where
  show failure = case failure of
    NotPositive field → shownWith "NotPositive" (show field)
    Negative field → shownWith "Negative" (show field)
    Unmet relation → shownWith "Unmet" (show relation)

type StyleErrors r = (invalidStyle ∷ NonEmptyArray StyleFailure | r)

-- | Ruling 7's values as amended (text gap 400, R1; band height 400,
-- | R3), and ruling 2's line weights.
referenceSettings ∷ Settings
referenceSettings =
  { fontSize: fromInt 1600
  , fontFamily: "\"Iowan Old Style\", \"Palatino Linotype\", Palatino, "
      <> "\"Book Antiqua\", Georgia, serif"
  , textGap: fromInt 400
  , slotGap: fromInt 800
  , wordPadding: fromInt 400
  , subjectDividerRise: fromInt 1400
  , subjectDividerDrop: fromInt 1400
  , objectDividerRise: fromInt 1400
  , attachmentGap: fromInt 800
  , slantExtension: fromInt 400
  , bandHeight: fromInt 400
  , margin: fromInt 1000
  , lines:
      { primary: { width: fromInt 150, pattern: Solid }
      , secondary: { width: fromInt 75, pattern: Solid }
      , connector: { width: fromInt 75, pattern: Dotted }
      }
  }

-- | The style, or every failure: lengths in field order, then the lines,
-- | and the relations. The metrics need no check of their own: each
-- | measure is a `Length`, never negative (T03 round 4, F5).
mkStyle ∷ ∀ r. TextMetrics → Settings → Either (Variant (StyleErrors r)) Style
mkStyle metrics settings = case NonEmptyArray.fromArray failures of
  Just every → Left (invalidStyle every)
  Nothing → either refuse Right checked
  where
  failures = lengthFailures settings
    <> Array.mapMaybe failureOf [ primary, secondary, connector ]
    <> relationFailures metrics settings
  failureOf = either Just (const Nothing)
  primary = lineStroke "primary" settings.lines.primary
  secondary = lineStroke "secondary" settings.lines.secondary
  connector = lineStroke "connector" settings.lines.connector
  checked = styleOf settings metrics <$> primary <*> secondary <*> connector
  refuse failure = Left (invalidStyle (NonEmptyArray.singleton failure))

settingsOf ∷ Style → Settings
settingsOf (Style style) = style.settings

-- | A text's advance and its font's ascent and descent, in units.
sizeOf
  ∷ Style → String → { advance ∷ Units, ascent ∷ Units, descent ∷ Units }
sizeOf (Style style) text =
  { advance: lengthUnits (style.metrics.advance text)
  , ascent: lengthUnits style.metrics.ascent
  , descent: lengthUnits style.metrics.descent
  }

strokeFor ∷ Style → Role → Stroke
strokeFor (Style style) role = case role of
  Primary → style.strokes.primary
  Secondary → style.strokes.secondary
  Connector → style.strokes.connector

invalidStyle ∷ ∀ r. NonEmptyArray StyleFailure → Variant (StyleErrors r)
invalidStyle = inj (Proxy ∷ Proxy "invalidStyle")

-- | The font size, the band height and each divider height must be
-- | positive (a divider of no height is not drawn, and one that does not
-- | rise and descend does not cross the line), and every other length at
-- | least zero, in field order.
lengthFailures ∷ Settings → Array StyleFailure
lengthFailures settings = Array.catMaybes
  [ positive "fontSize" settings.fontSize
  , notNegative "textGap" settings.textGap
  , notNegative "slotGap" settings.slotGap
  , notNegative "wordPadding" settings.wordPadding
  , positive "subjectDividerRise" settings.subjectDividerRise
  , positive "subjectDividerDrop" settings.subjectDividerDrop
  , positive "objectDividerRise" settings.objectDividerRise
  , notNegative "attachmentGap" settings.attachmentGap
  , notNegative "slantExtension" settings.slantExtension
  , positive "bandHeight" settings.bandHeight
  , notNegative "margin" settings.margin
  ]

-- | The relations layout relies on (R1). Words stand the text gap above
-- | their line and a slant's word the text gap off its slant, so each text
-- | box reaches `textGap - descent` from the centre of its own line, which
-- | must be at least half that line's width: twice the gap at least twice
-- | the descent plus the width, so that no half unit is rounded. A diagram
-- | may give any line any role, so the relation holds for every role
-- | layout can draw (T03 round 3, F2). It also keeps a slant's upper end,
-- | which reaches 3/10 of its width above the line it hangs from, clear of
-- | the words on that line. Dividers need no relation: layout places each
-- | by fitting its extent.
relationFailures ∷ TextMetrics → Settings → Array StyleFailure
relationFailures metrics settings = Array.catMaybes
  [ clears "textGap ≥ descent + primary width / 2" settings.lines.primary
  , clears "textGap ≥ descent + secondary width / 2"
      settings.lines.secondary
  , clears "textGap ≥ descent + connector width / 2"
      settings.lines.connector
  ]
  where
  twice length = length <> length
  descent = lengthUnits metrics.descent
  clears relation line
    | twice settings.textGap < twice descent <> line.width =
        Just (Unmet relation)
    | otherwise = Nothing

positive ∷ String → Units → Maybe StyleFailure
positive field length
  | length > fromInt 0 = Nothing
  | otherwise = Just (NotPositive field)

notNegative ∷ String → Units → Maybe StyleFailure
notNegative field length
  | length < fromInt 0 = Just (Negative field)
  | otherwise = Nothing

lineStroke ∷ String → Line → Either StyleFailure Stroke
lineStroke role line = note (NotPositive role)
  (mkStroke line.width line.pattern)

styleOf ∷ Settings → TextMetrics → Stroke → Stroke → Stroke → Style
styleOf settings metrics primary secondary connector = Style
  { settings, metrics, strokes: { primary, secondary, connector } }

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
