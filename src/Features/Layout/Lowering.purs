-- | How far down a coordination asks a phrase among its conjuncts to hang
-- | its object (P2-T04b ruling 4, owner ruling R1): from a step of its
-- | junction the coordination has chosen, or, as the bound of that
-- | choice, an em / 16 below a depth, a band below the lowest point of
-- | everything placed to the phrase's right
-- | (`Features.Layout.Coordination`); and a conjunct ready to be hung so,
-- | again and again, reusing the objects it has measured (owner ruling
-- | R2, `Features.Layout.ObjectCache`). A line asks the same of a phrase
-- | it passes under the next (G4d, `Features.Layout.UnderLine`).
module Features.Layout.Lowering
  ( Lowering(..)
  , Lowerable
  , Contained
  , HangConjunct
  , PrepareConjunct
  , afresh
  , eachTime
  , stepReach
  , unlowered
  , loweredFloor
  ) where

import Prelude

import Domain.Slope (modifierDimensions)

import Data.Either (Either)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Branch)
import Domain.Extent (Extent)
import Domain.Fragment (Fragment)
import Domain.Geometry (Point, Units, times)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Hanging (Hanging)
import Features.Layout.ObjectCache (Kept, Objects)
import Features.Layout.PhraseObject (stepsBeneath)
import Features.Layout.Style (Style)
import JS.BigInt (BigInt)

-- | The least step of the junction, or the depth the object's top must
-- | lie an em / 16 below.
data Lowering = FromStep Units | Beneath Units

derive instance Eq Lowering

-- | A conjunct ready to hang: hung, lowered as asked if it is, given the
-- | objects measured so far, with those it measured besides; and, hung
-- | from a step of its junction, a part of what it surely draws there, if
-- | that part can be known without hanging it (owner ruling R2 of the
-- | continuation, `Features.Layout.CoordinationDepth`).
type Lowerable =
  { hang ∷ Maybe Lowering → Objects → Either LayoutFailure (Kept Fragment)
  , within ∷
      (Contained → Boolean)
      → Units
      → Objects
      → Either LayoutFailure (Kept (Maybe Contained))
  }

-- | A part of what a conjunct draws: an extent moved a whole number of
-- | bands down and some units right, not yet moved, and an extent drawn
-- | where it stands.
type Contained =
  { extent ∷ Extent, bands ∷ BigInt, along ∷ Units, fixed ∷ Extent }

-- | How a coordination's conjunct is hung afresh, given its place among
-- | the conjuncts, how far down a phrase is asked to hang its object, if
-- | it is, and where it hangs: every hanging measured anew, nothing kept.
type HangConjunct =
  Int → Maybe Lowering → Hanging → Branch → Either LayoutFailure Fragment

-- | How a coordination's conjunct is made ready to hang, given its place
-- | among the conjuncts and where it hangs: passed in by the caller,
-- | which knows every kind of branch.
type PrepareConjunct =
  Int → Hanging → Branch → Either LayoutFailure Lowerable

-- | Each conjunct hung afresh at every lowering asked for, no object
-- | kept from one hanging to the next: the slow exact scan, which the
-- | tests compare layout's with (owner ruling R2).
afresh ∷ HangConjunct → PrepareConjunct
afresh hang index hanging branch = pure { hang: hungAfresh, within: unknown }
  where
  hungAfresh lowering objects = { value: _, objects }
    <$> hang index lowering hanging branch

-- | A conjunct hung anew each time it is asked, as it is asked: a slant,
-- | which a lowering from a step asks to reach that step (`stepReach`).
eachTime ∷ (Maybe Lowering → Either LayoutFailure Fragment) → Lowerable
eachTime hang = { hang: hungAsAsked, within: unknown }
  where
  hungAsAsked lowering objects = { value: _, objects } <$> hang lowering

-- | How long a slant asked to hang so must be, at least: a lowering from
-- | a step asks it to reach that step down the modifier lattice, as a
-- | joined group's last slant reaches its dashed line
-- | (`Features.Layout.CoordinationHanging`); any other asks nothing.
stepReach ∷ Maybe Lowering → Units
stepReach lowering = case lowering of
  Just (FromStep steps) → times modifierDimensions.length steps
  _ → mempty

-- | A conjunct hung once, the same however it is asked to hang.
unlowered ∷ Fragment → Lowerable
unlowered fragment = { hang: hungOnce, within: unknown }
  where
  hungOnce _ objects = pure { value: fragment, objects }

-- | The least step of the junction of a phrase attached at the point,
-- | its object rising the height given above its horizontal, given the
-- | least step it had and the lowering asked for.
loweredFloor ∷ Style → Point → Units → Units → Lowering → Units
loweredFloor style attachment rise floor lowering = max floor asked
  where
  asked = case lowering of
    FromStep steps → steps
    Beneath depth → stepsBeneath style attachment rise depth

-- | Nothing known of what a conjunct draws without hanging it.
unknown
  ∷ (Contained → Boolean)
  → Units
  → Objects
  → Either LayoutFailure (Kept (Maybe Contained))
unknown _ _ objects = pure { value: Nothing, objects }
