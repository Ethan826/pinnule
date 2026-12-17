-- | What makes settings drawable (T03 ruling 7 with R1, T04 ruling 3 and
-- | T04b ruling 4): each length in range, and each relation layout relies
-- | on. A failure names its field or its relation. Every relation is
-- | decided on whole units, doubled where a half would be rounded. Since
-- | T04b no relation reads the metrics: a word's descenders may cross its
-- | line, so the descent bounds nothing here.
module Features.Layout.StyleChecks
  ( lengthFailures
  , relationFailures
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Domain.Geometry (Units, fromInt)
import Domain.Slope (tickDimensions)
import Features.Layout.Settings
  ( Line
  , Settings
  , StyleFailure(..)
  , complementDividerRise
  )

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
  , notNegative "hangGap" settings.hangGap
  , notNegative "slotGap" settings.slotGap
  , positive "wordPadding" settings.wordPadding
  , positive "subjectDividerRise" settings.subjectDividerRise
  , positive "subjectDividerDrop" settings.subjectDividerDrop
  , positive "objectDividerRise" settings.objectDividerRise
  , notNegative "attachmentGap" settings.attachmentGap
  , notNegative "slantExtension" settings.slantExtension
  , notNegative "possessiveLeg" settings.possessiveLeg
  , positive "bandHeight" settings.bandHeight
  , notNegative "margin" settings.margin
  ]

-- | The relations, for every role, since a diagram may give any line any
-- | role (T03 round 3, F2): first each word's body clear of its line,
-- | then each slant's word clear of the line it hangs from, then each
-- | divider's visibility. The complement divider rises the object
-- | divider's rise rounded down to the tick's lattice, so it is checked at
-- | that rounded rise: a rise that passes for the object divider may round
-- | down to none (P3-T01 correction 2, F1).
relationFailures ∷ Settings → Array StyleFailure
relationFailures settings =
  Array.mapMaybe (clearOfLine "textGap" settings.textGap) roles
    <> Array.mapMaybe (clearOfLine "hangGap" settings.hangGap) roles
    <> Array.concatMap (visibility settings) dividers
  where
  roles = linesOf settings
  dividers =
    [ { field: "subjectDividerRise", height: settings.subjectDividerRise }
    , { field: "subjectDividerDrop", height: settings.subjectDividerDrop }
    , { field: "objectDividerRise", height: settings.objectDividerRise }
    , { field: "objectDividerRise rounded down to " <> show tickDimensions.fall
      , height: complementDividerRise settings
      }
    ]

-- | T04b ruling 4, replacing T04 ruling 3 (a). A word stands the text gap
-- | above the center of its line, and a slant's word the text gap off its
-- | slant, so its body clears the line's stroke when the gap is more than
-- | half the line's width: twice the gap more than the width. Its
-- | descenders may cross the line. A slant's word lies at least the hang
-- | gap below the center of the line it hangs from, so the same holds for
-- | the hang gap. The upper cap extends less than half the stroke width
-- | vertically,
-- | so the text gap keeps it below the bodies
-- | of the words there.
clearOfLine ∷ String → Units → NamedLine → Maybe StyleFailure
clearOfLine field gap { role, line }
  | twice gap > line.width = Nothing
  | otherwise = Just (touchesLine field role)

-- | T04 ruling 3 (b). A divider stands on the center of the baseline it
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

-- | T04b ruling 4 unmet, for a gap and a role.
touchesLine ∷ String → String → StyleFailure
touchesLine field role = Unmet (field <> " > " <> role <> " width / 2")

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
