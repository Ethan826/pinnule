-- | A compound appositive's large parentheses (P2-T05b ruling 3; *Key*
-- | pp. 56 and 57, HL 33.10 and 33.13): each one quadratic curve with an
-- | upright chord, drawn in the light stroke of a modifier's slant.
-- |
-- | - Height: the chord runs from an em / 4 above the top of the highest
-- |   conjunct's text box to an em / 4 below the lowest conjunct's line.
-- | - Bulge: "(" bulges left and ")" right. The control point is level
-- |   with the chord's midpoint, the sum of its ends halved and rounded
-- |   down, and a fifth of the chord's length, rounded half up, to the
-- |   side.
-- | - Placement: "(" stands the word padding before the first of the
-- |   fork's shared attachments, or before its opening apex when there are
-- |   none; ")" the word padding after the farthest of the conjunct lines'
-- |   right ends, every attachment on them, and the closing apex if any.
-- |
-- | This geometry has no published source: it is the owner's ruling of
-- | 2026-12-04, after the parentheses Reed and Kellogg draw, whose
-- | constants are em ratios or ratios of the chord, open to change on the
-- | owner's word after the previews.
module Features.Layout.Parentheses
  ( Bracket(..)
  , Chord
  , chordsOf
  , parenthesis
  , parenthesisFragment
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum, minimum)
import Data.Maybe (Maybe, fromMaybe)
import Domain.Curve (envelope, inkBox)
import Domain.Diagram (Role(..))
import Domain.Fragment (Fragment, extentOfShapes, unconnected)
import Domain.Geometry
  ( Point(..)
  , Units
  , divideRoundingDown
  , divideRoundingUp
  , fromInt
  , negateUnits
  , times
  )
import Domain.Primitive (Curve, Primitive(..))
import Features.Layout.ForkOutline (Outline)
import Features.Layout.Style (Style, fontOf, settingsOf, strokeFor, textGapFor)

-- | Which parenthesis: "(" bulges left, ")" right.
data Bracket = LeftParenthesis | RightParenthesis

derive instance Eq Bracket

instance Show Bracket where
  show bracket = case bracket of
    LeftParenthesis → "LeftParenthesis"
    RightParenthesis → "RightParenthesis"

-- | An upright chord: its x, and the y of its top and bottom ends.
type Chord = { x ∷ Units, top ∷ Units, bottom ∷ Units }

-- | How far past the words and the line a chord reaches: an em / 4.
reachDivisor ∷ Int
reachDivisor = 4

-- | The bulge is a fifth of the chord: twice the length plus five, over
-- | ten, rounds a fifth half up.
bulgeNumerator ∷ Int
bulgeNumerator = 2

bulgeHalf ∷ Int
bulgeHalf = 5

bulgeDenominator ∷ Int
bulgeDenominator = 10

-- | The two chords for a fork's outline, in its coordinates, or nothing
-- | for a fork with no opening apex.
chordsOf ∷ Style → Outline → Maybe { opening ∷ Chord, closing ∷ Chord }
chordsOf style outline = ado
  apex ← outline.opening
  topLine ← minimum (map _.y outline.lines)
  bottomLine ← maximum (map _.y outline.lines)
  farthest ← maximum (rightEnds outline)
  in
    { opening: chordAt
        (fromMaybe apex outline.firstShared <> negateUnits padding)
        topLine
        bottomLine
    , closing: chordAt (farthest <> padding) topLine bottomLine
    }
  where
  padding = (settingsOf style).wordPadding
  chordAt x topLine bottomLine =
    { x, top: chordTop style topLine, bottom: bottomLine <> reach style }

-- | The parenthesis on the chord, its control point a fifth of the
-- | chord to its side, level with the chord's midpoint.
parenthesis ∷ Style → Bracket → Chord → Curve
parenthesis style bracket chord =
  { from: Point { x: chord.x, y: chord.top }
  , control: Point { x: chord.x <> sideways bracket bulge, y: middle }
  , to: Point { x: chord.x, y: chord.bottom }
  , stroke: strokeFor style Secondary
  }
  where
  bulge = fifthOf (chord.bottom <> negateUnits chord.top)
  middle = divideRoundingDown (chord.top <> chord.bottom) 2

-- | The curve as a fragment: its primitive, its envelope as its one
-- | shape, its ink box as its bounds, and its envelope's extent.
parenthesisFragment ∷ Style → Curve → Fragment
parenthesisFragment style curve = unconnected
  { bounds: inkBox curve
  , anchors:
      { left: curve.from
      , right: curve.from
      , attachments: []
      , marked: { first: curve.from, last: curve.from }
      }
  , primitives: [ CurvePrimitive curve ]
  , shapes: [ envelope curve ]
  , extent: extentOfShapes (settingsOf style).bandHeight [ envelope curve ]
  , junctions: []
  , crossings: []
  }

-- | The lines' right ends, every attachment on them and the closing apex.
rightEnds ∷ Outline → Array Units
rightEnds outline = map _.end outline.lines <> outline.attachments
  <> Array.fromFoldable outline.closing

-- | An em / 4 above the top of the text box of words on the line at the
-- | height given: their baseline the text gap above the line, their box
-- | the font's ascent above that.
chordTop ∷ Style → Units → Units
chordTop style line = line
  <> negateUnits ((textGapFor style Secondary) <> (fontOf style).ascent)
  <> negateUnits (reach style)

-- | An em / 4, rounded up as every fraction of the em is.
reach ∷ Style → Units
reach style = divideRoundingUp (settingsOf style).fontSize reachDivisor

-- | A fifth of the length, rounded half up.
fifthOf ∷ Units → Units
fifthOf length = divideRoundingDown
  (times bulgeNumerator length <> fromInt bulgeHalf)
  bulgeDenominator

-- | The bulge to the bracket's side: left for "(", right for ")".
sideways ∷ Bracket → Units → Units
sideways bracket bulge = case bracket of
  LeftParenthesis → negateUnits bulge
  RightParenthesis → bulge
