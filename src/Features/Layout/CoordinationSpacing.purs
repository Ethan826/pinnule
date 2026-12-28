-- | The spacing of joined modifiers, as the *Key* draws them (notation
-- | reference 2.13; G4b steps 1, 2 and 4), worked in whole units from the
-- | line the group hangs from:
-- |
-- | - the dashed line's center lies below that line's center by the
-- |   greater of two depths: half the line's stroke and one and a half
-- |   tall letters, rounded up, where the print stands it (39 groups
-- |   measured, median 1.53 tall letters below the line's lower edge);
-- |   and the reach of the font's descent below the line, a hair, a
-- |   tall letter and the dashed line's text gap, so that a label's
-- |   letters clear the descenders of the words above in any font. The
-- |   reach is the descent less the line's text gap, and at least half
-- |   its stroke; under a leg, which carries no words, it is half the
-- |   stroke. It is the font's, not the words', so every sentence in a
-- |   style hangs its groups at the same depth;
-- | - each conjunction stands on the dashed line as a word on its line,
-- |   its base the dashed line's text gap above the line's center; its
-- |   box is a tall letter high and as deep as its own deepest
-- |   descender (`Features.Layout.ForkWritten`, `labelOf` with ink);
-- | - a conjunct before the last hangs from the point where its slant
-- |   meets the modifier lattice at or below the dashed line's center;
-- | - a label keeps a hair from the stroke of the slant on each side,
-- |   measured at right angles to it, as the clearance oracle measures
-- |   (`Features.Layout.Clearance`): for a slant through (q, 0), a point
-- |   (x, y) on its upper right lies (fall × (x - q) - run × y) / length
-- |   from its center. The box's lower left decides the left slant, its
-- |   upper right the right one. A wider gap centers the label in the
-- |   room left over, rounded down.
module Features.Layout.CoordinationSpacing
  ( Margins
  , Clearances
  , marginsOf
  , dashedDepth
  , labelBaseline
  , lineDepth
  , hangingSteps
  , edgeSteps
  , leftClearance
  , rightClearance
  , roomOf
  , labelOffset
  ) where

import Prelude

import Domain.Slope (modifierDimensions)

import Domain.Diagram (Role)
import Domain.Geometry
  ( Units
  , divideRoundingDown
  , divideRoundingUp
  , halfRoundedUp
  , negateUnits
  , times
  )
import Domain.Primitive (strokeWidth)
import Features.Layout.SlantSpacing (Support(..), strokeEdge)
import Features.Layout.Style
  ( Style
  , fontOf
  , settingsOf
  , sixteenthOfEm
  , strokeFor
  , tallLetterOf
  , textGapFor
  )

-- | What the spacing is worked from: the hair, the width of a conjunct's
-- | slant, half the dashed stroke's width rounded up, the dashed line's
-- | depth, its text gap, and the tall letter.
type Margins =
  { hair ∷ Units
  , slantWidth ∷ Units
  , halfConnector ∷ Units
  , depth ∷ Units
  , textGap ∷ Units
  , tall ∷ Units
  }

-- | How far a label keeps from the slant on its left and on its right,
-- | from its start and its end.
type Clearances = { left ∷ Units, right ∷ Units }

-- | Three halves: the dashed line stands one and a half tall letters
-- | below the line's edge (G4b, the print's median 1.53).
printedHalves ∷ Int
printedHalves = 3

-- | The margins of a group hanging with the support given, its conjuncts
-- | in the role given, the line crossing them in the joiner's role.
marginsOf ∷ Style → Support → Role → Role → Margins
marginsOf style support role joinerRole =
  { hair: sixteenthOfEm (settingsOf style)
  , slantWidth: strokeWidth (strokeFor style role)
  , halfConnector: halfRoundedUp (strokeWidth (strokeFor style joinerRole))
  , depth: dashedDepth style support role joinerRole
  , textGap: textGapFor style joinerRole
  , tall: tallLetterOf style
  }

-- | How far below the center of the line the group hangs from the dashed
-- | line's center stands: the greater of the printed depth and the depth
-- | that clears the font's descent.
dashedDepth ∷ Style → Support → Role → Role → Units
dashedDepth style support role joinerRole = max printed clearOfWords
  where
  edge = strokeEdge style support role
  tall = tallLetterOf style
  printed = edge <> divideRoundingUp (times printedHalves tall) 2
  clearOfWords = descentReach style support edge
    <> sixteenthOfEm (settingsOf style)
    <> tall
    <> textGapFor style joinerRole

-- | How far below the line every label's baseline stands.
labelBaseline ∷ Margins → Units
labelBaseline margins = margins.depth <> negateUnits margins.textGap

-- | How far below the line the dashed line's center stands.
lineDepth ∷ Margins → Units
lineDepth margins = margins.depth

-- | How many steps down its slant each conjunct before the last hangs.
hangingSteps ∷ Margins → Units
hangingSteps margins = divideRoundingUp margins.depth modifierDimensions.fall

-- | The first step down a slant at or below the dashed line's lower edge.
edgeSteps ∷ Margins → Units
edgeSteps margins = divideRoundingUp (margins.depth <> margins.halfConnector)
  modifierDimensions.fall

-- | The least distance from the left slant to a label's start, given how
-- | deep its box reaches below its base: its box's lower-left corner a
-- | hair beyond the slant's stroke.
leftClearance ∷ Margins → Units → Units
leftClearance margins descent = divideRoundingUp
  ( times (2 * modifierDimensions.run) (labelBaseline margins <> descent)
      <> strokeMargin margins
  )
  (2 * modifierDimensions.fall)

-- | The least distance from a label's end to the right slant: its box's
-- | upper-right corner a hair beyond the slant's stroke.
rightClearance ∷ Margins → Units
rightClearance margins = divideRoundingUp
  ( strokeMargin margins
      <> negateUnits (times (2 * modifierDimensions.run) labelTop)
  )
  (2 * modifierDimensions.fall)
  where
  labelTop = labelBaseline margins <> negateUnits margins.tall

-- | The room a label with the advance given needs between two slants.
roomOf ∷ Clearances → Units → Units
roomOf clearances advance = clearances.left <> advance <> clearances.right

-- | How far right of the gap's left slant a label starts, in a gap of the
-- | width given: its left clearance and half the room left over, rounded
-- | down.
labelOffset ∷ Clearances → Units → Units → Units
labelOffset clearances width advance =
  clearances.left <> divideRoundingDown slack 2
  where
  slack = width <> negateUnits (roomOf clearances advance)

-- | How far the font's descent reaches below the center of the line a
-- | group hangs from: the descent less the line's text gap, and at least
-- | half its stroke; under a leg or a dash, which carry no words, half
-- | the stroke.
descentReach ∷ Style → Support → Units → Units
descentReach style support edge = case support of
  UnderWords lineRole → wordsReach lineRole
  BesideDivider lineRole → wordsReach lineRole
  UnderLeg → edge
  UnderDash _ → edge
  where
  wordsReach lineRole = max edge
    ((fontOf style).descent <> negateUnits (textGapFor style lineRole))

-- | Twice the length times the hair, and the length times the slant's
-- | width: the numerator of a hair beyond half the stroke.
strokeMargin ∷ Margins → Units
strokeMargin margins =
  times (2 * modifierDimensions.length) margins.hair
    <> times modifierDimensions.length margins.slantWidth
