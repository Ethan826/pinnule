-- | The constants of layout in one record (T03 ruling 7, amended by R1
-- | and R3, and by T04b rulings 1 and 2, which make every spacing a
-- | fraction of the em whatever the font), and the font family a drawing
-- | names (T04 ruling 5). Lengths are in units, a thousandth of an SVG
-- | user unit.
-- | `Features.Layout.Style` checks a record against the metrics it will be
-- | measured with.
module Features.Layout.Settings
  ( Settings
  , Line
  , StyleFailure(..)
  , complementDividerRise
  , referenceFontSize
  , settingsAt
  , sixteenthOfEm
  , serifStack
  , fontFamilyFor
  ) where

import Prelude

import Domain.Slope (tickDimensions)

import Data.String as String
import Domain.Geometry
  ( Units
  , divideRoundingDown
  , divideRoundingUp
  , fromInt
  , halfRoundedUp
  , times
  )
import Domain.Primitive (Pattern(..))

-- | The constants of layout. `textGap` is the space between the center
-- | of a line and the baseline of the text written on it; `hangGap` is
-- | the least distance from the center of a line down to the highest
-- | corner of the text box of a slant's word hanging from it;
-- | `wordPadding` lies at each end of a slot's words; `attachmentGap` is
-- | the least distance between two slants' attachment points;
-- | `slantExtension` is how far a slant runs past the end of its word;
-- | `possessiveLeg` is the least length of the level leg from a relative
-- | possessive's port to its slant's middle, an em and a half, so the
-- | connector stands well clear of the slant (P3-T02c, R4);
-- | `bandHeight` is the height of the bands in which a slot's extent is
-- | measured (R3). `margin` is for the SVG writer.
type Settings =
  { fontSize ∷ Units
  , fontFamily ∷ String
  , textGap ∷ Units
  , hangGap ∷ Units
  , slotGap ∷ Units
  , wordPadding ∷ Units
  , subjectDividerRise ∷ Units
  , subjectDividerDrop ∷ Units
  , objectDividerRise ∷ Units
  , attachmentGap ∷ Units
  , slantExtension ∷ Units
  , possessiveLeg ∷ Units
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
referenceFontSize = fromInt 16000

half ∷ Fraction
half = { numerator: 1, denominator: 2 }

quarter ∷ Fraction
quarter = { numerator: 1, denominator: 4 }

sixteenth ∷ Fraction
sixteenth = { numerator: 1, denominator: 16 }

threeEighths ∷ Fraction
threeEighths = { numerator: 3, denominator: 8 }

fiveEighths ∷ Fraction
fiveEighths = { numerator: 5, denominator: 8 }

sevenEighths ∷ Fraction
sevenEighths = { numerator: 7, denominator: 8 }

threeHalves ∷ Fraction
threeHalves = { numerator: 3, denominator: 2 }

-- | The Primary stroke width as a fraction of the em (G2a ruling 4).
primaryStroke ∷ Fraction
primaryStroke = { numerator: 3, denominator: 32 }

-- | The Secondary and Connector stroke width (G2a ruling 4).
lightStroke ∷ Fraction
lightStroke = { numerator: 3, denominator: 64 }

-- | The settings for any font at a size (T04b rulings 1 and 2): the text
-- | gap is Primary width / 2 + em / 16, so a word's body sits a sixteenth
-- | of an em above its line and its descenders pass through it, as on
-- | ruled paper; the hang gap is Primary width / 2 + 3/8 em; every other
-- | spacing is a fraction of the em; each half and fraction is rounded up
-- | to a whole unit, so the style scales with its font. At 1600 the stroke
-- | fractions give T03's widths.
-- | The family is the serif stack alone; a drawing in a configured font
-- | names it first (`fontFamilyFor`).
settingsAt ∷ Units → Settings
settingsAt fontSize =
  { fontSize
  , fontFamily: serifStack
  , textGap: halfRoundedUp primaryWidth <> ofEm sixteenth
  , hangGap: halfRoundedUp primaryWidth <> ofEm threeEighths
  , slotGap: ofEm half
  , wordPadding: ofEm quarter
  , subjectDividerRise: ofEm sevenEighths
  , subjectDividerDrop: ofEm sevenEighths
  , objectDividerRise: ofEm sevenEighths
  , attachmentGap: ofEm half
  , slantExtension: ofEm quarter
  , possessiveLeg: ofEm threeHalves
  , bandHeight: ofEm quarter
  , margin: ofEm fiveEighths
  , lines:
      { primary: { width: primaryWidth, pattern: Solid }
      , secondary: { width: lightWidth, pattern: Solid }
      , connector: { width: lightWidth, pattern: Dotted }
      }
  }
  where
  primaryWidth = ofEm primaryStroke
  lightWidth = ofEm lightStroke
  ofEm fraction = fractionOf fraction fontSize

-- | How high the complement divider stands: the object divider's rise
-- | rounded down to whole steps of the tick's slope, so that its top is
-- | a whole point (P3-T01 ruling 3). Layout draws it
-- | (`Features.Layout.Dividers`) and the style checks that it shows
-- | (`Features.Layout.StyleChecks`).
complementDividerRise ∷ Settings → Units
complementDividerRise settings =
  times fall (divideRoundingDown settings.objectDividerRise fall)
  where
  fall = tickDimensions.fall

-- | A sixteenth of the settings' em, rounded up to a whole unit: the
-- | clearance a word's body keeps above its line, and a slant's word
-- | below the descenders above it (T04b rulings 1 and 2).
sixteenthOfEm ∷ Settings → Units
sixteenthOfEm settings = fractionOf sixteenth settings.fontSize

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
