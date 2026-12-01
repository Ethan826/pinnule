-- | The constants of layout in one record (T03 ruling 7, amended by R1,
-- | R3 and, for configured fonts, T04's owner ruling R1, which derives
-- | them from the font), and the font family a drawing names (T04 ruling
-- | 5). Lengths are in units, a hundredth of an SVG user unit.
-- | `Features.Layout.Style` checks a record against the metrics it will be
-- | measured with.
module Features.Layout.Settings
  ( Settings
  , Line
  , StyleFailure(..)
  , referenceFontSize
  , settingsAt
  , serifStack
  , fontFamilyFor
  ) where

import Prelude

import Data.String as String
import Domain.Geometry
  ( Units
  , divideRoundingUp
  , fromInt
  , halfRoundedUp
  , times
  )
import Domain.Primitive (Pattern(..))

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

-- | A fraction of the em, as a numerator over a positive denominator.
type Fraction = { numerator ∷ Int, denominator ∷ Int }

-- | T03's serif families, tried in order where the configured font is
-- | not installed.
serifStack ∷ String
serifStack = "\"Iowan Old Style\", \"Palatino Linotype\", Palatino, "
  <> "\"Book Antiqua\", Georgia, serif"

-- | The font size configured fonts are drawn at (T03 ruling 7).
referenceFontSize ∷ Units
referenceFontSize = fromInt 1600

half ∷ Fraction
half = { numerator: 1, denominator: 2 }

quarter ∷ Fraction
quarter = { numerator: 1, denominator: 4 }

sixteenth ∷ Fraction
sixteenth = { numerator: 1, denominator: 16 }

fiveEighths ∷ Fraction
fiveEighths = { numerator: 5, denominator: 8 }

sevenEighths ∷ Fraction
sevenEighths = { numerator: 7, denominator: 8 }

-- | The Primary stroke width (T03 ruling 2).
primaryWidth ∷ Units
primaryWidth = fromInt 150

-- | The Secondary and Connector stroke width (T03 ruling 2).
lightWidth ∷ Units
lightWidth = fromInt 75

-- | The settings for a font at a size, given its descent there (owner
-- | ruling R1): the text gap is descent + Primary width / 2 + em / 16, so
-- | a word clears its line with a sixteenth of an em to spare; every other
-- | spacing is a fraction of the em, rounded up to a whole unit, so the
-- | style scales with its font; the stroke widths are absolute (T03 ruling
-- | 2). At 1600 the fractions give T03's values. The family is the serif
-- | stack alone; a drawing in a configured font names it first
-- | (`fontFamilyFor`).
settingsAt ∷ { fontSize ∷ Units, descent ∷ Units } → Settings
settingsAt font =
  { fontSize: font.fontSize
  , fontFamily: serifStack
  , textGap: font.descent <> halfRoundedUp primaryWidth <> ofEm sixteenth
  , slotGap: ofEm half
  , wordPadding: ofEm quarter
  , subjectDividerRise: ofEm sevenEighths
  , subjectDividerDrop: ofEm sevenEighths
  , objectDividerRise: ofEm sevenEighths
  , attachmentGap: ofEm half
  , slantExtension: ofEm quarter
  , bandHeight: ofEm quarter
  , margin: ofEm fiveEighths
  , lines:
      { primary: { width: primaryWidth, pattern: Solid }
      , secondary: { width: lightWidth, pattern: Solid }
      , connector: { width: lightWidth, pattern: Dotted }
      }
  }
  where
  ofEm fraction = fractionOf fraction font.fontSize

-- | The configured family as a CSS string, a backslash and a quotation
-- | mark escaped (CSS Syntax Level 3, section 4.3.5), then the serif
-- | stack.
fontFamilyFor ∷ String → String
fontFamilyFor family = "\"" <> escaped <> "\", " <> serifStack
  where
  escaped = escape "\"" (escape "\\" family)
  escape character text = String.replaceAll (String.Pattern character)
    (String.Replacement ("\\" <> character))
    text

-- | The fraction of a length, rounded up to a whole unit: the product is
-- | taken exactly before the one division.
fractionOf ∷ Fraction → Units → Units
fractionOf fraction length =
  divideRoundingUp (times fraction.numerator length) fraction.denominator

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
