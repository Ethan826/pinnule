-- | Where a group of modifiers moves when it cannot hang centered (G4c
-- | ruling 2, which supersedes G2c ruling 4 and G2d ruling 5): to the
-- | whole position nearest the exact midpoint at which its slants clear
-- | the descenders, on either side. Nearness is measured in half units
-- | from the exact midpoint, before any rounding, so a midpoint of 2.5
-- | with 3 forbidden takes 2, half a unit away, not 4; when both sides are
-- | as near, the right one wins. The left side is the least clear position
-- | of the intervals mirrored about zero, negated
-- | (`Features.Layout.Descenders`).
module Features.Layout.NearerSide (nearestClear, nearestShift) where

import Prelude

import Data.Array as Array
import Domain.Geometry
  ( Units
  , divideRoundingDown
  , divideRoundingUp
  , negateUnits
  , times
  )
import Domain.Primitive (Primitive)
import Features.Layout.Descenders
  ( Clearance
  , Forbidden
  , forbiddenBy
  , leastClear
  )

-- | The clear whole position nearest the midpoint, which is given twice
-- | over so that a half unit stays exact; the right one when both sides
-- | are as near.
nearestClear ∷ Units → Array Forbidden → Units
nearestClear twice forbidden = nearerOf twice
  (leastClear (divideRoundingUp twice 2) forbidden)
  (greatestClear (divideRoundingDown twice 2) forbidden)

-- | The whole distance nearest the midpoint, given twice over, by which
-- | the primitives can move along the line so that no slant among them
-- | hanging from the line comes within the margin of a box; the slants
-- | are looked for only when some word on the line descends.
nearestShift ∷ Clearance → Array Primitive → Units → Units
nearestShift clearance primitives twice
  | Array.null clearance.boxes = divideRoundingUp twice 2
  | otherwise = nearestClear twice (forbiddenBy clearance primitives)

-- | The right position, unless the left lies strictly nearer the
-- | midpoint given twice over.
nearerOf ∷ Units → Units → Units → Units
nearerOf twice right left =
  if rightGap <= leftGap then right else left
  where
  rightGap = times 2 right <> negateUnits twice
  leftGap = twice <> negateUnits (times 2 left)

-- | The greatest whole position at or below the ceiling in no forbidden
-- | interval: the least clear one of the mirrored intervals, negated.
greatestClear ∷ Units → Array Forbidden → Units
greatestClear ceiling forbidden =
  negateUnits (leastClear (negateUnits ceiling) (map mirrored forbidden))
  where
  mirrored interval =
    { after: negateUnits interval.before, before: negateUnits interval.after }
