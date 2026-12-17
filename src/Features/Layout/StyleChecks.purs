-- | What makes settings drawable (T03 ruling 7 with R1, T04 ruling 3 and
-- | T04b ruling 4): each length in range, and each relation layout relies
-- | on. A failure names its field or its relation. Every relation is
-- | decided on whole units. The tall-letter metric sets the default
-- | divider heights (G2b ruling 2).
module Features.Layout.StyleChecks
  ( lengthFailures
  , relationFailures
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Domain.Geometry
  ( Units
  , divideRoundingUp
  , fromInt
  , halfRoundedUp
  , negateUnits
  )
import Features.Layout.Settings
  ( Line
  , Settings
  , StyleFailure(..)
  , gapForWidth
  , hundredths
  , markLength
  , tickRise
  )

-- | A line's settings with the name of its role.
type NamedLine = { role ∷ String, line ∷ Line }

-- | The font size, the word padding, the band height and each divider
-- | height must be positive, and every other length at least zero, in
-- | field order. A word padding of one or more gives every slot's stretch
-- | a length of at least two, so a baseline has positive length whatever
-- | its words measure (T04 ruling 3, c). A divider of no height is not
-- | drawn, and the band height divides.
lengthFailures ∷ Units → Settings → Array StyleFailure
lengthFailures tallLetter settings = Array.catMaybes
  [ positive "fontSize" settings.fontSize
  , notNegative "textGap" settings.textGap
  , notNegative "hangGap" settings.hangGap
  , notNegative "slotGap" settings.slotGap
  , positive "wordPadding" settings.wordPadding
  , positive "subjectDividerRise" (resolve settings.subjectDividerRise)
  , positive "subjectDividerDrop" (resolve settings.subjectDividerDrop)
  , positive "objectDividerRise" (resolve settings.objectDividerRise)
  , positive "complementDividerRise" (resolve settings.complementDividerRise)
  , notNegative "attachmentGap" settings.attachmentGap
  , notNegative "slantExtension" (resolve settings.slantExtension)
  , notNegative "possessiveLeg" settings.possessiveLeg
  , positive "bandHeight" settings.bandHeight
  , notNegative "margin" settings.margin
  ]
  where
  resolve = markLength tallLetter

-- | The relations, for every role, since a diagram may give any line any
-- | role (T03 round 3, F2): first each word's body clear of its line,
-- | then each slant's word clear of the line it hangs from, then each
-- | divider's visibility, using its rise rounded to the lattice for the
-- | complement divider (G2b ruling 2).
relationFailures ∷ Units → Settings → Array StyleFailure
relationFailures tallLetter settings =
  Array.mapMaybe textClear roles
    <> Array.mapMaybe (clearOfLine "hangGap" settings.hangGap) roles
    <> Array.concatMap visible roles
  where
  roles = linesOf settings
  textClear named = clearOfLine "textGap"
    (gapForWidth settings named.line.width)
    named
  visible named = visibility tallLetter settings named

-- | A center gap clears a line when twice the gap exceeds the width.
-- | Text gaps are adjusted to the width of each carrier (G2b ruling 4).
clearOfLine ∷ String → Units → NamedLine → Maybe StyleFailure
clearOfLine field gap { role, line }
  | twice gap > line.width = Nothing
  | otherwise = Just (touchesLine field role)

-- | T04 ruling 3 (b). A divider stands on the center of the baseline it
-- | crosses or rises from. At least one stroke width must show beyond
-- | the edge. The complement's rise is checked after rounding.
visibility ∷ Units → Settings → NamedLine → Array StyleFailure
visibility tallLetter settings { role, line } = Array.mapMaybe shows
  [ { field: "subjectDividerRise", height: resolve settings.subjectDividerRise }
  , { field: "subjectDividerDrop", height: resolve settings.subjectDividerDrop }
  , { field: "objectDividerRise", height: resolve settings.objectDividerRise }
  , { field: "complementDividerRise", height: tick }
  ]
  where
  edge = halfRoundedUp line.width
  resolve length = divideRoundingUp (markLength tallLetter length) hundredths
  tick = tickRise tallLetter edge settings.complementDividerRise
    <> negateUnits edge
  shows divider
    | divider.height < line.width =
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
  Unmet (field <> " ≥ " <> role <> " width")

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
