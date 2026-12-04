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
-- | - the dotted line stands at the least depth whose stroke lies an
-- |   em / 16, the hair text keeps from a stroke (T04b ruling 1), below
-- |   every label's box: the box's bottom, the hair, and half the dotted
-- |   stroke's width, rounded up;
-- | - each conjunct hangs from the point where its slant crosses the
-- |   least depth on the lattice of whole steps of (3, 4) at or below the
-- |   dotted line, so that it hangs as it would from a line there;
-- | - a gap is at least as wide as lets its label's box lie the hair
-- |   beyond both slants' strokes, measured at right angles to them, as
-- |   the clearance oracle measures (`Features.Layout.Clearance`): for a
-- |   slant through (q, 0) along (3, 4) of width w, a point (x, y) on its
-- |   upper right lies (4 (x - q) - 3 y) / 5 from its center line, so the
-- |   box's lower-left corner keeps 8 (x - q) ≥ 6 bottom + 10 hair + 5 w
-- |   from the slant on its left, and its upper-right corner
-- |   8 (q' - x - advance) ≥ 10 hair + 5 w - 6 top from the one on its
-- |   right. A wider gap centers its label in the room it leaves.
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
import Features.Layout.TextBox (slopeFall, slopeLength, slopeRun)

-- | What the spacing is worked from: the hair, the width of a conjunct's
-- | slant, half the dotted stroke's width rounded up, the depth of a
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
  , labelTop: max (dropBelowLine style) belowStroke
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

-- | How far below the line the dotted line's center stands.
lineDepth ∷ Margins → Units
lineDepth margins =
  labelBottom margins <> margins.hair <> margins.halfConnector

-- | How many steps of (3, 4) down its slant each conjunct hangs.
hangingSteps ∷ Margins → Units
hangingSteps margins = divideRoundingUp (lineDepth margins) slopeFall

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
-- | 8 d ≥ 6 bottom + 10 hair + 5 w.
leftClearance ∷ Margins → Units
leftClearance margins = divideRoundingUp
  ( times (2 * slopeRun) (labelBottom margins)
      <> times (2 * slopeLength) margins.hair
      <> times slopeLength margins.slantWidth
  )
  (2 * slopeFall)

-- | The least distance from the label's end to the right slant:
-- | 8 d ≥ 10 hair + 5 w - 6 top.
rightClearance ∷ Margins → Units
rightClearance margins = divideRoundingUp
  ( times (2 * slopeLength) margins.hair
      <> times slopeLength margins.slantWidth
      <> negateUnits (times (2 * slopeRun) margins.labelTop)
  )
  (2 * slopeFall)
