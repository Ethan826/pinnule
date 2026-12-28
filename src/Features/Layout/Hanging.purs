-- | A slant with the branches of the words that modify it, measured as one
-- | fragment hanging where it is told (notation reference 2.6 and 2.7,
-- | P2-T02 rulings 3 and 4, owner ruling R1). Each dependent hangs beside
-- | its principal from the left end of its own leg
-- | (`Features.Layout.Leg`), parallel to its principal, and is itself a
-- | branch, hung by the function the caller passes, so the same rule holds
-- | at every depth and for every kind of branch. The legs leave the
-- | principal in the author's order, the first ahead of the principal's
-- | word if it passes an em / 16 clear of it there and otherwise below
-- | it, and each later one below that word and the dependents before it;
-- | the principal
-- | runs on past its last leg by the slant extension. Every leg and
-- | dependent slant, to any depth, is drawn in the role of the slant the
-- | branch hangs from (ruling 3).
-- |
-- | Every piece is built where it stands, its extent taken from its exact
-- | polygon at its true height; nothing is moved but along x, which keeps
-- | extents exact.
module Features.Layout.Hanging
  ( Hanging
  , HangBranch
  , Principal
  , Hung
  , principalOf
  , hungSlant
  , hungSlantReaching
  , dependentsFrom
  , pastLeg
  , branchRole
  , hasDependents
  ) where

import Prelude

import Domain.Slope (modifierDimensions)

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Foldable (foldM)
import Data.Maybe (Maybe(..), maybe)
import Domain.Diagram (Branch(..), Role)
import Domain.Fragment (Fragment)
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
import Features.Layout.Failure (LayoutFailure, measured)
import Features.Layout.Leg
  ( Support(..)
  , firstLegSteps
  , leavesAheadOfWord
  , legFragment
  , legLength
  , legStepsBelow
  )
import Features.Layout.Reserved (overlayClear)
import Features.Layout.Slant
  ( SlantAnchor
  , SlantWord(..)
  , projection
  , slantAt
  , wordBoxAt
  , wordOffset
  )
import Features.Layout.Style (Style, extensionOf, sizeOf)
import Features.Layout.TextBox (TextSize)

-- | Where a branch attaches, the role it and everything hanging from it
-- | are drawn in, and what the line it hangs from carries.
type Hanging = SlantAnchor

-- | How any branch is hung, given where: passed in by the caller, which
-- | knows every kind of branch (`Features.Layout.Branch`).
type HangBranch = Hanging → Branch → Either LayoutFailure Fragment

-- | A principal as its dependents see it: where it hangs, its word's size,
-- | and the lowest point of its word's box, which every leg clears that
-- | does not pass ahead of the word.
type Principal =
  { hanging ∷ Hanging
  , size ∷ TextSize
  , wordBottom ∷ Units
  , wordProjection ∷ Units
  }

-- | The dependents hung so far: their legs and fragments in order, how
-- | many steps down the principal the last leg leaves, and the lowest
-- | point of them all.
type Hung =
  { fragments ∷ Array Fragment, lastSteps ∷ Maybe Units, bottom ∷ Maybe Units }

-- | The role a branch is given in the diagram, which it hangs in at the
-- | top of a slot.
branchRole ∷ Branch → Role
branchRole branch = case branch of
  Slant slant → slant.role
  Phrase phrase → phrase.role
  Coordination coordination → coordination.role

-- | Whether the branch reaches below and to the side of its own slant: a
-- | slant with dependents, or any phrase, whose horizontal and object
-- | reach right and whose adverbs hang left (P2-T02 ruling 5, P2-T03
-- | ruling 5), or any coordination, whose later slants stand to the
-- | right of its first (P2-T04b ruling 4).
hasDependents ∷ Branch → Boolean
hasDependents branch = case branch of
  Slant slant → not (Array.null slant.dependents)
  Phrase _ → true
  Coordination _ → true

principalOf ∷ Style → SlantWord → Hanging → TextSize → Principal
principalOf style kind hanging size =
  { hanging
  , size
  , wordBottom: yOf (maxCorner (wordBoxAt style kind hanging size))
  , wordProjection: projection
      (wordOffset style hanging.role hanging.support kind)
  }

-- | The slant, in the role it hangs in, and its dependents in that role.
hungSlant
  ∷ HangBranch
  → Style
  → Hanging
  → { role ∷ Role, word ∷ String, dependents ∷ Array Branch }
  → Either LayoutFailure Fragment
hungSlant hang style hanging slant =
  hungSlantReaching hang style (fromInt 0) hanging slant

-- | The slant, as `hungSlant` hangs it, reaching at least the length
-- | given: a joined group's last slant drawn through its dashed line
-- | (`Features.Layout.CoordinationHanging`).
hungSlantReaching
  ∷ HangBranch
  → Style
  → Units
  → Hanging
  → { role ∷ Role, word ∷ String, dependents ∷ Array Branch }
  → Either LayoutFailure Fragment
hungSlantReaching hang style least hanging slant = do
  size ← measured (sizeOf style slant.word)
  hung ← dependentsFrom hang style (principalOf style ModifierWord hanging size)
    slant.dependents
  withDependents style hanging slant.word size { hung, least }

-- | Each dependent hung in turn below the ones before it.
dependentsFrom
  ∷ HangBranch → Style → Principal → Array Branch → Either LayoutFailure Hung
dependentsFrom hang style principal dependents =
  foldM (hangNext hang style principal) none dependents
  where
  none = { fragments: [], lastSteps: Nothing, bottom: Nothing }

-- | The principal's length that runs the extension past a leg leaving
-- | `steps` down it.
pastLeg ∷ Units → Units → Units
pastLeg extension steps = times modifierDimensions.length steps <> extension

-- | The principal's slant, then each leg and dependent in turn; refused
-- | if a shape of one meets a ray of another, which no depth down the
-- | principal clears (P3-T02a ruling 3, `Features.Layout.Reserved`).
withDependents
  ∷ Style
  → Hanging
  → String
  → TextSize
  → { hung ∷ Hung, least ∷ Units }
  → Either LayoutFailure Fragment
withDependents style hanging word size { hung, least } = overlayClear style
  "a leg below the dependents"
  principal.anchors
  (NonEmptyArray.cons' principal hung.fragments)
  where
  extension = extensionOf style
  reach = max least (maybe (fromInt 0) (pastLeg extension) hung.lastSteps)
  principal = slantAt style hanging reach word size

-- | The next dependent, on its own leg, both in the principal's role.
hangNext
  ∷ HangBranch
  → Style
  → Principal
  → Hung
  → Branch
  → Either LayoutFailure Hung
hangNext hang style principal hung dependent =
  hungWith <$> hang hanging dependent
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
nextLegSteps style principal bottom =
  maybe firstLeg belowWordAnd bottom
  where
  role = principal.hanging.role
  support = principal.hanging.support
  top = yOf principal.hanging.attachment
  belowWordAnd below = legStepsBelow style support role top
    (max principal.wordBottom below)
  ahead = firstLegSteps style support role
  clearsWord = leavesAheadOfWord style role principal.size
    principal.wordProjection
    ahead
  firstLeg = if clearsWord then ahead else belowWordAnd principal.wordBottom

-- | The lower of the bottom so far and the fragment's.
lowest ∷ Maybe Units → Fragment → Units
lowest bottom fragment = maybe below (max below) bottom
  where
  below = yOf (maxCorner fragment.bounds)

-- | `length` to the left, level.
leftward ∷ Units → Offset
leftward length = Offset { x: negateUnits length, y: fromInt 0 }

-- | `steps` steps along the slant.
stepsDown ∷ Units → Offset
stepsDown steps = Offset
  { x: times modifierDimensions.run steps
  , y: times modifierDimensions.fall steps
  }

yOf ∷ Point → Units
yOf (Point point) = point.y
