-- | A slant with the slants of the words that modify it, measured as one
-- | fragment with its attachment at the origin (notation reference 2.6
-- | and 2.7, P2-T02 rulings 3 and 4, owner ruling R1). Each dependent
-- | hangs beside its principal from the left end of its own leg
-- | (`Features.Layout.Leg`), parallel to its principal, and is itself a
-- | branch, so the same rule holds at every depth. The legs leave the
-- | principal in the author's order, the first ahead of the principal's
-- | word if it passes an em / 16 clear of it there and otherwise below
-- | it, and each later one below that word and the dependents before it,
-- | and
-- | the principal runs on past its last leg by the slant
-- | extension. A dependent's word starts as any slant's word does, the
-- | drop below its own slant's start; the leg's length keeps it clear of
-- | the principal's stroke and of the principal's descenders. Every leg
-- | and dependent slant, to any depth, is drawn in the role of the slant
-- | the branch hangs from (ruling 3), whatever role the diagram gives the
-- | dependent.
-- |
-- | Every piece is built where it stands, its extent taken from its exact
-- | polygon at its true height; nothing is moved but along x, which keeps
-- | extents exact.
module Features.Layout.Branch
  ( branchFragment
  , hasDependents
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Foldable (foldM)
import Data.Maybe (Maybe(..), maybe)
import Domain.Diagram (Branch(..), Role)
import Domain.Fragment (Fragment, overlayAll)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , displace
  , fromInt
  , maxCorner
  , negateUnits
  , times
  )
import Domain.TextMetrics (Unmeasurable)
import Features.Layout.Leg
  ( Support(..)
  , firstLegSteps
  , leavesAheadOfWord
  , legFragment
  , legLength
  , legStepsBelow
  )
import Features.Layout.Slant (slantAt, wordBoxAt)
import Features.Layout.Style (Style, settingsOf, sizeOf)
import Features.Layout.TextBox (TextSize, slopeFall, slopeLength, slopeRun)

-- | Where a slant attaches, the role it and everything hanging from it
-- | are drawn in, and what the line it hangs from carries.
type Hanging = { attachment ∷ Point, role ∷ Role, support ∷ Support }

-- | A principal as its dependents see it: where it hangs, its word's size,
-- | and the lowest point of its word's box, which every leg clears that
-- | does not pass ahead of the word.
type Principal = { hanging ∷ Hanging, size ∷ TextSize, wordBottom ∷ Units }

-- | The dependents hung so far: their legs and fragments in order, how
-- | many steps down the principal the last leg leaves, and the lowest
-- | point of them all.
type Hung =
  { fragments ∷ Array Fragment, lastSteps ∷ Maybe Units, bottom ∷ Maybe Units }

-- | The branch attached at the origin, in its own role, or the first word
-- | in tree order that the font cannot measure.
branchFragment ∷ Style → Branch → Either Unmeasurable Fragment
branchFragment style branch@(Slant slant) = hungAt style atOrigin branch
  where
  atOrigin =
    { attachment: Point { x: fromInt 0, y: fromInt 0 }
    , role: slant.role
    , support: UnderWords
    }

-- | Whether any slant hangs from the branch's slant.
hasDependents ∷ Branch → Boolean
hasDependents (Slant slant) = not (Array.null slant.dependents)

-- | The slant, in the role it hangs in, and its dependents in that role.
hungAt ∷ Style → Hanging → Branch → Either Unmeasurable Fragment
hungAt style hanging (Slant slant) = do
  size ← sizeOf style slant.word
  hung ← dependentsOf style (principalOf style hanging size) slant.dependents
  pure (withDependents style hanging slant.word size hung)

principalOf ∷ Style → Hanging → TextSize → Principal
principalOf style hanging size =
  { hanging
  , size
  , wordBottom: yOf (maxCorner (wordBoxAt style hanging.attachment size))
  }

-- | The principal's slant, then each leg and dependent in turn.
withDependents ∷ Style → Hanging → String → TextSize → Hung → Fragment
withDependents style hanging word size hung = overlayAll
  principal.anchors
  (NonEmptyArray.cons' principal hung.fragments)
  where
  extension = (settingsOf style).slantExtension
  reach = maybe (fromInt 0) (pastLeg extension) hung.lastSteps
  principal = slantAt style { attachment: hanging.attachment, reach }
    { role: hanging.role, word }
    size

-- | The principal's length that runs the extension past a leg leaving
-- | `steps` down it.
pastLeg ∷ Units → Units → Units
pastLeg extension steps = times slopeLength steps <> extension

-- | Each dependent hung in turn below the ones before it.
dependentsOf
  ∷ Style → Principal → Array Branch → Either Unmeasurable Hung
dependentsOf style principal dependents =
  foldM (hangNext style principal) none dependents
  where
  none = { fragments: [], lastSteps: Nothing, bottom: Nothing }

-- | The next dependent, on its own leg, both in the principal's role.
hangNext
  ∷ Style → Principal → Hung → Branch → Either Unmeasurable Hung
hangNext style principal hung dependent =
  hungWith <$> hungAt style hanging dependent
  where
  role = principal.hanging.role
  steps = nextLegSteps style principal hung.bottom
  departure = displace principal.hanging.attachment (stepsDown steps)
  end = displace departure (leftward (legLength style role))
  hanging = { attachment: end, role, support: UnderLeg }
  leg = legFragment style role departure end
  hungWith fragment =
    { fragments: hung.fragments <> [ leg, fragment ]
    , lastSteps: Just steps
    , bottom: Just (lowest hung.bottom fragment)
    }

-- | How many steps down the principal the next leg leaves, given the
-- | lowest point of the dependents hung before it, if any. The first leg
-- | leaves as far below the line the principal hangs from as what that
-- | line carries asks (`firstLegSteps`), if it passes an em / 16 ahead of
-- | the principal's word there, and otherwise below that word (review
-- | round 3, F1); each later one below everything hung before it and
-- | below the principal's word, both taken as one column.
nextLegSteps ∷ Style → Principal → Maybe Units → Units
nextLegSteps style principal bottom = maybe firstLeg belowWordAnd bottom
  where
  role = principal.hanging.role
  support = principal.hanging.support
  top = yOf principal.hanging.attachment
  belowWordAnd = legStepsBelow style support role top
    <<< max principal.wordBottom
  ahead = firstLegSteps style support role
  firstLeg =
    if leavesAheadOfWord style role principal.size ahead then ahead
    else belowWordAnd principal.wordBottom

-- | The lower of the bottom so far and the fragment's.
lowest ∷ Maybe Units → Fragment → Units
lowest bottom fragment = maybe below (max below) bottom
  where
  below = yOf (maxCorner fragment.bounds)

-- | `length` to the left, level.
leftward ∷ Units → Offset
leftward length = Offset { x: negateUnits length, y: fromInt 0 }

-- | `steps` steps of (3, 4).
stepsDown ∷ Units → Offset
stepsDown steps = Offset
  { x: times slopeRun steps, y: times slopeFall steps }

yOf ∷ Point → Units
yOf (Point point) = point.y
