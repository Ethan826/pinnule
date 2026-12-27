-- | The leg that joins a modifier's own modifier to it (notation
-- | reference 2.7, P2-T02 ruling 4 as owner ruling R1 refines it). The
-- | dependent hangs beside its principal, on a slant parallel to the
-- | principal's, on its lower left, from the left end of a level leg that
-- | leaves the principal partway down. Every value is derived from the
-- | clearances layout already keeps:
-- |
-- | - the leg's length times fall / length of the slope gives the gap
-- |   between slants at right angles. This is at least the dependent's
-- |   gap off its slant (the text gap in whole normal steps), the ascent,
-- |   and the larger of half the
-- |   principal's width and the depth its descenders reach past its slant
-- |   (the descent less that gap) plus an em / 16, so the dependent's
-- |   word, which reads between the two slants, clears the principal's
-- |   stroke and word by the hair text keeps from a line (T04b ruling 1);
-- | - the first leg leaves the principal at the least whole step at which
-- |   its top lies the drop below the center of the line the principal
-- |   hangs from: under a line of words, the larger of the hang gap and
-- |   the reach of that line's descenders plus an em / 16, as a slanted
-- |   word's box does (T04b ruling 2); under a leg, which carries no
-- |   text, the hang gap alone; the dependent's slant starts no higher
-- |   than the leg's top, and its word hangs a slanted word's drop below
-- |   the slant's start; if a leg there would not pass an em / 16 ahead
-- |   of the principal's own word, the first leg leaves below that word
-- |   as a later leg does;
-- | - each later leg leaves at the least whole step at which its top lies
-- |   an em / 16 below the lowest point of the dependents before it and of
-- |   the principal's word, which it would otherwise cross: their whole
-- |   extent, taken as one column, a degenerate case of Kennedy's fit
-- |   ("Drawing Trees", 1996) on the transposed axis;
-- | - the leg ends at the dependent slant's start, with no overhang.
module Features.Layout.Leg
  ( module Features.Layout.SlantSpacing
  , legLeavesAhead
  , legLength
  , firstLegSteps
  , leavesAheadOfWord
  , legStepsBelow
  , legFragment
  ) where

import Prelude

import Domain.Slope (modifierDimensions, Slope, dimensions, modifierSlant)

import Domain.Diagram (Role)
import Domain.Extent (extentOf)
import Domain.Fragment (Fragment, unconnected)
import Domain.Geometry
  ( Point
  , Units
  , divideRoundingUp
  , negateUnits
  , times
  )
import Domain.Primitive (Primitive(..), segmentBounds, strokeWidth)
import Features.Layout.Slant (dropBelowLine)
import Features.Layout.SlantSpacing (Support(..))
import Features.Layout.StrokePolygon (levelPolygon)
import Features.Layout.Style
  ( Style
  , fontOf
  , settingsOf
  , sixteenthOfEm
  , strokeFor
  , textGapFor
  )
import Features.Layout.TextBox
  ( TextSize
  , angleAllowance
  )

-- | The least whole leg length whose projection across the slant clears
-- | the text gap, ascent, and an em / 16 beyond the greater of the
-- | principal's half stroke width or its descenders off the slant (R1).
legLength ∷ Style → Role → Units
legLength style role = divideRoundingUp
  ( times (2 * modifierDimensions.length) clearance
      <> max (times modifierDimensions.length width)
        (times (2 * modifierDimensions.length) descenders)
  )
  (2 * modifierDimensions.fall)
  where
  font = fontOf style
  clearance = textGapFor style role <> font.ascent
    <> sixteenthOfEm (settingsOf style)
  width = legWidth style role
  descenders = font.descent <> negateUnits (textGapFor style role)

-- | How many steps along the slant down the principal the first leg leaves: the
-- | first step whose drop by the slant's fall leaves the stroke's top
-- | edge below the required drop.
firstLegSteps ∷ Style → Support → Role → Units
firstLegSteps style support role = divideRoundingUp
  (times 2 (dropBelow style support) <> legWidth style role)
  (2 * modifierDimensions.fall)

-- | Whether the first leg clears the principal's word along its slant.
leavesAheadOfWord ∷ Style → Role → TextSize → Units → Units → Boolean
leavesAheadOfWord style role size wordProjection steps =
  legLeavesAhead modifierSlant
    { wordProjection
    , legSteps: steps
    , width: legWidth style role
    , clearance: sixteenthOfEm (settingsOf style) <> angleAllowance size
    }

-- | The lower right corner of the leg projects another half width
-- | times fall / length along the slant. Compare in twice the length
-- | to keep this projection exact even when the fall is odd.
legLeavesAhead
  ∷ Slope
  → { wordProjection ∷ Units
    , legSteps ∷ Units
    , width ∷ Units
    , clearance ∷ Units
    }
  → Boolean
legLeavesAhead slope leg = legEnd <= wordStart
  where
  { fall, length } = dimensions slope
  twiceLength = 2 * length
  stepsScale = twiceLength * length
  legEnd = times stepsScale leg.legSteps <> times fall leg.width
    <> times twiceLength leg.clearance
  wordStart = times 2 leg.wordProjection

-- | How many steps down the principal a later leg leaves: no fewer than
-- | the first's, and the least t whose leg's top lies an em / 16 below
-- | `bottom`, the lowest point of the dependents before it and of the
-- | principal's word, for a principal attached at height `top`:
-- | compare twice the drop to keep half the stroke width exact.
legStepsBelow ∷ Style → Support → Role → Units → Units → Units
legStepsBelow style support role top bottom =
  max (firstLegSteps style support role)
    ( divideRoundingUp (times 2 depth <> legWidth style role)
        (2 * modifierDimensions.fall)
    )
  where
  depth = bottom <> sixteenthOfEm (settingsOf style) <> negateUnits top

-- | A leg from where it leaves the principal to where the dependent's
-- | slant starts, drawn in the principal's role (P2-T02 ruling 3).
legFragment ∷ Style → Role → Point → Point → Fragment
legFragment style role departure end = unconnected
  { bounds: segmentBounds segment
  , anchors:
      { left: end
      , right: departure
      , attachments: [ end ]
      , marked: { first: end, last: departure }
      }
  , primitives: [ SegmentPrimitive segment ]
  , shapes: [ polygon ]
  , extent: extentOf (settingsOf style).bandHeight polygon
  , junctions: []
  , crossings: []
  }
  where
  segment = { from: departure, to: end, stroke: strokeFor style role }
  polygon = levelPolygon segment

-- | How far below the center of the line it hangs from a principal's
-- | first leg must lie: the drop a slanted word keeps under words, and
-- | the hang gap alone under a leg (P2-T02, review round 2, F2).
dropBelow ∷ Style → Support → Units
dropBelow style (UnderWords role) = dropBelowLine style role
dropBelow style (BesideDivider role) = dropBelowLine style role
dropBelow style UnderLeg = (settingsOf style).hangGap
dropBelow style (UnderDash _) = (settingsOf style).hangGap

legWidth ∷ Style → Role → Units
legWidth style role = strokeWidth (strokeFor style role)
