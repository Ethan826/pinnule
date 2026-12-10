-- | The leg that joins a modifier's own modifier to it (notation
-- | reference 2.7, P2-T02 ruling 4 as owner ruling R1 refines it). The
-- | dependent hangs beside its principal, on a slant parallel to the
-- | principal's, on its lower left, from the left end of a level leg that
-- | leaves the principal partway down. Every value is derived from the
-- | clearances layout already keeps:
-- |
-- | - the leg's length L puts the two slants 4 L / 5 apart, at right
-- |   angles, at least the dependent's gap off its slant (the text gap in
-- |   whole fifths) plus the ascent plus the larger of half the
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
  ( Support(..)
  , legLength
  , firstLegSteps
  , leavesAheadOfWord
  , legStepsBelow
  , legFragment
  ) where

import Prelude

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
import Features.Layout.Slant (dropBelowLine, offSlant, wordSteps)
import Features.Layout.StrokePolygon (levelPolygon)
import Features.Layout.Style
  ( Style
  , fontOf
  , settingsOf
  , sixteenthOfEm
  , strokeFor
  )
import Features.Layout.TextBox
  ( TextSize
  , angleAllowance
  , slopeFall
  , slopeLength
  )

-- | What the line a principal hangs from carries: words, whose
-- | descenders its legs must clear, or nothing, as a leg does.
data Support = UnderWords | UnderLeg

-- | The least whole length L of a leg from a principal of this role (R1):
-- | 4 L / 5 ≥ gap + ascent + max(width / 2, descent - gap) + em / 16,
-- | that is 8 L ≥ 10 (gap + ascent + em / 16) + max(5 width,
-- | 10 (descent - gap)), with no half unit rounded.
legLength ∷ Style → Role → Units
legLength style role = divideRoundingUp
  ( times (2 * slopeLength) clearance
      <> max (times slopeLength width) (times (2 * slopeLength) descenders)
  )
  (2 * slopeFall)
  where
  font = fontOf style
  clearance = offSlant style <> font.ascent
    <> sixteenthOfEm (settingsOf style)
  width = legWidth style role
  descenders = font.descent <> negateUnits (offSlant style)

-- | How many steps of (3, 4) down the principal the first leg leaves: the
-- | least t whose leg's top, 4 t - width / 2 below the principal's
-- | attachment, lies the drop below it: 8 t ≥ 2 × drop + width.
firstLegSteps ∷ Style → Support → Role → Units
firstLegSteps style support role = divideRoundingUp
  (times 2 (dropBelow style support) <> legWidth style role)
  (2 * slopeFall)

-- | Whether a first leg leaving `steps` down a principal of this role
-- | passes an em / 16 ahead of the principal's word, of this size (review
-- | round 3, F1). Measured along the slant, as the separating axis of
-- | the two shapes (Gottschalk, Lin and Manocha, "OBBTree", 1996): the
-- | leg's farthest corner, its lower right, lies 5 t + 2 width / 5 along,
-- | and the word's box, grown by its angle allowance, starts 5 a less
-- | that allowance along, so 25 t + 2 width + 5 (em / 16 + allowance)
-- | ≤ 25 a.
leavesAheadOfWord ∷ Style → Role → TextSize → Units → Boolean
leavesAheadOfWord style role size steps =
  times (slopeLength * slopeLength) steps <> times 2 (legWidth style role)
    <> times slopeLength (sixteenthOfEm (settingsOf style) <> allowance)
    <= times (slopeLength * slopeLength) (wordSteps style)
  where
  allowance = angleAllowance size

-- | How many steps down the principal a later leg leaves: no fewer than
-- | the first's, and the least t whose leg's top lies an em / 16 below
-- | `bottom`, the lowest point of the dependents before it and of the
-- | principal's word, for a principal attached at height `top`:
-- | 8 t ≥ 2 (bottom + em / 16 - top) + width.
legStepsBelow ∷ Style → Support → Role → Units → Units → Units
legStepsBelow style support role top bottom =
  max (firstLegSteps style support role)
    (divideRoundingUp (times 2 depth <> legWidth style role) (2 * slopeFall))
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
dropBelow style UnderWords = dropBelowLine style
dropBelow style UnderLeg = (settingsOf style).hangGap

legWidth ∷ Style → Role → Units
legWidth style role = strokeWidth (strokeFor style role)
