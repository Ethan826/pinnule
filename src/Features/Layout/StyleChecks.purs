-- | What makes settings drawable with given metrics (T03 ruling 7 with R1,
-- | and T04 ruling 3): each length in range, and each relation layout
-- | relies on. A failure names its field or its relation. Every relation
-- | is decided on whole units, doubled where a half would be rounded.
module Features.Layout.StyleChecks
  ( lengthFailures
  , relationFailures
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Domain.Geometry (Units, fromInt)
import Domain.TextMetrics (TextMetrics, lengthUnits)
import Features.Layout.Settings (Line, Settings, StyleFailure(..))

-- | A line's settings with the name of its role.
type NamedLine = { role ∷ String, line ∷ Line }

-- | The font size, the word padding, the band height and each divider
-- | height must be positive, and every other length at least zero, in
-- | field order. A word padding of one or more gives every slot's stretch
-- | a length of at least two, so a baseline has positive length whatever
-- | its words measure (T04 ruling 3, c). A divider of no height is not
-- | drawn, and the band height divides.
lengthFailures ∷ Settings → Array StyleFailure
lengthFailures settings = Array.catMaybes
  [ positive "fontSize" settings.fontSize
  , notNegative "textGap" settings.textGap
  , notNegative "slotGap" settings.slotGap
  , positive "wordPadding" settings.wordPadding
  , positive "subjectDividerRise" settings.subjectDividerRise
  , positive "subjectDividerDrop" settings.subjectDividerDrop
  , positive "objectDividerRise" settings.objectDividerRise
  , notNegative "attachmentGap" settings.attachmentGap
  , notNegative "slantExtension" settings.slantExtension
  , positive "bandHeight" settings.bandHeight
  , notNegative "margin" settings.margin
  ]

-- | The relations, for every role, since a diagram may give any line any
-- | role (T03 round 3, F2): first each word's clearance, then each
-- | divider's visibility.
relationFailures ∷ TextMetrics → Settings → Array StyleFailure
relationFailures metrics settings =
  Array.mapMaybe (clearance metrics settings) roles
    <> Array.concatMap (visibility settings) dividers
  where
  roles = linesOf settings
  dividers =
    [ { field: "subjectDividerRise", height: settings.subjectDividerRise }
    , { field: "subjectDividerDrop", height: settings.subjectDividerDrop }
    , { field: "objectDividerRise", height: settings.objectDividerRise }
    ]

-- | R1, kept as T04 ruling 3 (a). Words stand the text gap above their
-- | line and a slant's word the text gap off its slant, so each text box
-- | reaches `textGap - descent` from the centre of its own line, which
-- | must be at least half that line's width: twice the gap at least twice
-- | the descent plus the width. It also keeps a slant's upper end, which
-- | reaches 3/10 of its width above the line it hangs from, clear of the
-- | words on that line.
clearance ∷ TextMetrics → Settings → NamedLine → Maybe StyleFailure
clearance metrics settings { role, line } =
  if twice settings.textGap < required then Just (Unmet relation)
  else Nothing
  where
  required = twice (lengthUnits metrics.descent) <> line.width
  relation = "textGap ≥ descent + " <> role <> " width / 2"

-- | T04 ruling 3 (b). A divider stands on the centre of the baseline it
-- | crosses or rises from, so half the baseline's width hides it; at least
-- | one full stroke width must show beyond the baseline's edge: twice the
-- | height at least three times the width. The baseline may have any role.
visibility
  ∷ Settings → { field ∷ String, height ∷ Units } → Array StyleFailure
visibility settings divider = Array.mapMaybe shows (linesOf settings)
  where
  shows { role, line }
    | twice divider.height < line.width <> twice line.width =
        Just (hiddenBeyond divider.field role)
    | otherwise = Nothing

linesOf ∷ Settings → Array NamedLine
linesOf settings =
  [ { role: "primary", line: settings.lines.primary }
  , { role: "secondary", line: settings.lines.secondary }
  , { role: "connector", line: settings.lines.connector }
  ]

-- | Relation (b) unmet, for a divider and a role.
hiddenBeyond ∷ String → String → StyleFailure
hiddenBeyond field role =
  Unmet (field <> " ≥ " <> role <> " width / 2 + " <> role <> " width")

twice ∷ Units → Units
twice length = length <> length

positive ∷ String → Units → Maybe StyleFailure
positive field length
  | length > fromInt 0 = Nothing
  | otherwise = Just (NotPositive field)

notNegative ∷ String → Units → Maybe StyleFailure
notNegative field length
  | length < fromInt 0 = Just (Negative field)
  | otherwise = Nothing
