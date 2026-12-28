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
  , MarkLength(..)
  , StyleFailure(..)
  , hundredths
  , markLength
  , gapForWidth
  , tickRise
  , referenceFontSize
  , settingsAt
  , sixteenthOfEm
  , serifStack
  , fontFamilyFor
  ) where

import Prelude

import Data.String as String
import Domain.Geometry
  ( Units
  , divideRoundingDown
  , divideRoundingUp
  , fromInt
  , halfRoundedUp
  , negateUnits
  , times
  )
import Domain.Slope (tickDimensions)

-- | The constants of layout. `textGap` is the space from a Primary line's
-- | center to the text baseline. Other strokes keep the same edge gap.
-- | `hangGap` sets the minimum drop for legs (`Features.Layout.Leg`);
-- | joined modifiers' labels take their drop from the supporting line's
-- | edge, the tall letter, the font's descent and the text gap (G4b,
-- | `Features.Layout.CoordinationSpacing`);
-- | `wordPadding` sets the initial arrangement of a slot's words;
-- | solved line stretches use half a tall letter (G2d ruling 1).
-- | `attachmentGap` is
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
  , wordPadding ∷ Units
  , subjectDividerRise ∷ MarkLength
  , subjectDividerDrop ∷ MarkLength
  , objectDividerRise ∷ MarkLength
  , complementDividerRise ∷ MarkLength
  , attachmentGap ∷ Units
  , slantExtension ∷ MarkLength
  , possessiveLeg ∷ Units
  , bandHeight ∷ Units
  , margin ∷ Units
  , lines ∷ { primary ∷ Line, secondary ∷ Line, connector ∷ Line }
  }

-- | How a line of one role is drawn.
type Line = { width ∷ Units, dashed ∷ Boolean }

-- | A measure that scales with the font's tall letter, or a length in
-- | layout units supplied by a caller.
data MarkLength = HundredthsOfTallLetter Int | FixedLength Units

derive instance Eq MarkLength

instance Show MarkLength where
  show (HundredthsOfTallLetter count) = shownWith "HundredthsOfTallLetter"
    (show count)
  show (FixedLength length) = shownWith "FixedLength" (show length)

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

threeHalves ∷ Fraction
threeHalves = { numerator: 3, denominator: 2 }

-- | The Primary stroke width as a fraction of the em (G2a ruling 4).
primaryStroke ∷ Fraction
primaryStroke = { numerator: 3, denominator: 32 }

-- | The gap from a stroke's edge to its letters (G2b ruling 4).
textEdgeGap ∷ Fraction
textEdgeGap = { numerator: 3, denominator: 32 }

-- | The Secondary and Connector stroke width (G2a ruling 4).
lightStroke ∷ Fraction
lightStroke = { numerator: 3, denominator: 64 }

-- | One whole layout unit in the units used by `markLength`.
hundredths ∷ Int
hundredths = 100

-- | The divider and tick heights from their line (G2b ruling 2).
subjectHeight ∷ MarkLength
subjectHeight = HundredthsOfTallLetter 65

objectHeight ∷ MarkLength
objectHeight = HundredthsOfTallLetter 77

complementHeight ∷ MarkLength
complementHeight = HundredthsOfTallLetter 84

-- | The modifier's tail after the word (G2b ruling 5).
modifierTail ∷ MarkLength
modifierTail = HundredthsOfTallLetter 46

-- | The measure in hundredths of a layout unit before rounding.
markLength ∷ Units → MarkLength → Units
markLength tallLetter (HundredthsOfTallLetter count) = times count tallLetter
markLength _ (FixedLength length) = times hundredths length

-- | G2b rulings 4 and 9: keep the same gap beyond every stroke's
-- | half-width, rounding each half-width up to a whole unit.
gapForWidth ∷ Settings → Units → Units
gapForWidth settings width = settings.textGap <> halfRoundedUp width
  <> negateUnits (halfRoundedUp settings.lines.primary.width)

-- | G2b ruling 2: round the distance from the center of the baseline
-- | to the nearest step of the complement tick.
tickRise ∷ Units → Units → MarkLength → Units
tickRise tallLetter halfWidth length = times fall steps
  where
  fall = tickDimensions.fall
  rise = markLength tallLetter length <> times hundredths halfWidth
  lattice = hundredths * fall
  steps = divideRoundingDown (rise <> fromInt (lattice / 2)) lattice

-- | G2b rulings 2, 4 and 5 set the divider heights, text gap and slant
-- | extension. The hang gap for legs stays at Primary
-- | width / 2 + 3/8 em. Fractions of the em are rounded up.
-- | The family is the serif stack alone; a drawing in a configured font
-- | names it first (`fontFamilyFor`).
settingsAt ∷ Units → Settings
settingsAt fontSize =
  { fontSize
  , fontFamily: serifStack
  , textGap: halfRoundedUp primaryWidth <> ofEm textEdgeGap
  , hangGap: halfRoundedUp primaryWidth <> ofEm threeEighths
  , wordPadding: ofEm quarter
  , subjectDividerRise: subjectHeight
  , subjectDividerDrop: subjectHeight
  , objectDividerRise: objectHeight
  , complementDividerRise: complementHeight
  , attachmentGap: ofEm half
  , slantExtension: modifierTail
  , possessiveLeg: ofEm threeHalves
  , bandHeight: ofEm quarter
  , margin: ofEm fiveEighths
  , lines:
      { primary: { width: primaryWidth, dashed: false }
      , secondary: { width: lightWidth, dashed: false }
      , connector: { width: lightWidth, dashed: true }
      }
  }
  where
  primaryWidth = ofEm primaryStroke
  lightWidth = ofEm lightStroke
  ofEm fraction = fractionOf fraction fontSize

-- | A sixteenth of the settings' em, rounded up to a whole unit: the
-- | clearance a slant's word keeps below the descenders above it
-- | (G2b ruling 10), and the margin used for other collisions.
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
