-- | The spacing of coordinated modifiers (P2-T04b rulings 2 and 3), each
-- | value the least that meets margins layout already keeps, worked in
-- | whole units from the line the coordination hangs from:
-- |
-- | - each gap's label stands upright, its box's top the drop a slant's
-- |   word keeps below the line (`Features.Layout.Slant`, `dropBelowLine`:
-- |   the hang gap, and an em / 16 below the descenders of the words on
-- |   the line), and an em / 16 below the edge of the line's stroke,
-- |   taken as the heaviest the style draws, since the label is text
-- |   (P2-T04b review round 5, F4; continuation ruling 6);
-- | - the dashed line stands at the least depth whose stroke lies an
-- |   em / 16, the hair text keeps from a stroke (T04b ruling 1), below
-- |   every label's box: the box's bottom, the hair, and half the dashed
-- |   stroke's width, rounded up;
-- | - each conjunct hangs from the point where its slant crosses the
-- |   least depth on the modifier lattice at or below the
-- |   dashed line, so that it hangs as it would from a line there;
-- | - a gap is at least as wide as lets its label's box lie the hair
-- |   beyond both slants' strokes, measured at right angles to them, as
-- |   the clearance oracle measures (`Features.Layout.Clearance`): for a
-- |   slant through (q, 0), a point (x, y) on its upper right lies
-- |   (fall × (x - q) - run × y) / length from its center. Use the box's
-- |   lower left for the slant on the left and its upper right for the
-- |   slant on the right. A wider gap centers the label in the extra room.
module Features.Layout.CoordinationSpacing
  ( Margins
  , marginsOf
  , labelBaseline
  , lineDepth
  , hangingSteps
  , gapWidth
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
import Features.Layout.Slant (dropBelowLine)
import Features.Layout.Style
  ( Style
  , fontOf
  , heaviestStroke
  , settingsOf
  , sixteenthOfEm
  , strokeFor
  )

-- | What the spacing is worked from: the hair, the width of a conjunct's
-- | slant, half the dashed stroke's width rounded up, the depth of a
-- | label's box's top below the line, and the font's ascent and descent.
type Margins =
  { hair ∷ Units
  , slantWidth ∷ Units
  , halfConnector ∷ Units
  , labelTop ∷ Units
  , ascent ∷ Units
  , descent ∷ Units
  }

-- | The margins for conjuncts drawn in the role given, the line crossing
-- | them in the joiner's role.
marginsOf ∷ Style → Role → Role → Margins
marginsOf style role joinerRole =
  { hair
  , slantWidth: strokeWidth (strokeFor style role)
  , halfConnector: halfRoundedUp (strokeWidth (strokeFor style joinerRole))
  , labelTop: max (dropBelowLine style role) belowStroke
  , ascent: font.ascent
  , descent: font.descent
  }
  where
  font = fontOf style
  hair = sixteenthOfEm (settingsOf style)
  belowStroke = halfRoundedUp (strokeWidth (heaviestStroke style)) <> hair

-- | How far below the line every label's baseline stands.
labelBaseline ∷ Margins → Units
labelBaseline margins = margins.labelTop <> margins.ascent

-- | How far below the line the dashed line's center stands.
lineDepth ∷ Margins → Units
lineDepth margins =
  labelBottom margins <> margins.hair <> margins.halfConnector

-- | How many steps along the slant down its slant each conjunct hangs.
hangingSteps ∷ Margins → Units
hangingSteps margins = divideRoundingUp (lineDepth margins)
  modifierDimensions.fall

-- | The least width of a gap whose label has the advance given.
gapWidth ∷ Margins → Units → Units
gapWidth margins advance =
  leftClearance margins <> advance <> rightClearance margins

-- | How far right of the gap's left slant its label starts, in a gap of
-- | the width given, centered in the room the gap leaves.
labelOffset ∷ Margins → Units → Units → Units
labelOffset margins width advance =
  leftClearance margins <> divideRoundingDown slack 2
  where
  slack = width <> negateUnits (gapWidth margins advance)

-- | How far below the line every label's box ends.
labelBottom ∷ Margins → Units
labelBottom margins = labelBaseline margins <> margins.descent

-- | The least distance from the left slant to the label's start:
-- | Use the box's lower-left corner.
leftClearance ∷ Margins → Units
leftClearance margins = divideRoundingUp
  ( times (2 * modifierDimensions.run) (labelBottom margins)
      <> times (2 * modifierDimensions.length) margins.hair
      <> times modifierDimensions.length margins.slantWidth
  )
  (2 * modifierDimensions.fall)

-- | The least distance from the label's end to the right slant:
-- | Use the box's upper-right corner.
rightClearance ∷ Margins → Units
rightClearance margins = divideRoundingUp
  ( times (2 * modifierDimensions.length) margins.hair
      <> times modifierDimensions.length margins.slantWidth
      <> negateUnits (times (2 * modifierDimensions.run) margins.labelTop)
  )
  (2 * modifierDimensions.fall)
