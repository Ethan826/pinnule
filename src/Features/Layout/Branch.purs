-- | Where every kind of branch and the slot meet. A slot measures its
-- | branches (`Features.Layout.Slot`), a slant hangs its dependents
-- | (`Features.Layout.Hanging`), and a phrase hangs its adverbs and
-- | measures its object as a slot (`Features.Layout.Phrase`); each of
-- | those modules takes the measuring it needs as a function, and this one
-- | ties them together, so that a phrase inside a phrase's object, to any
-- | depth, is measured by the same rules as one under a baseline. A branch
-- | at the top of a baseline's slot hangs in its own role under the slot's
-- | words; one hanging from another, or from a phrase's horizontal, hangs
-- | in the role of what it hangs from (P2-T03 ruling 3).
module Features.Layout.Branch
  ( branchFragment
  , slotFragment
  ) where

import Prelude

import Data.Either (Either)
import Domain.Diagram (Branch(..), Role, Slot)
import Domain.Fragment (Fragment, shift)
import Domain.Geometry (Point(..), fromInt)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Hanging (Hanging, branchRole, hungSlant)
import Features.Layout.Leg (Support(..))
import Features.Layout.Phrase (hungPhrase)
import Features.Layout.PhraseObject
  ( Precision(..)
  , branchPrecisions
  , precisionAt
  )
import Features.Layout.Slot (SlotParts, slotFragmentWith)
import Features.Layout.Style (Style)

-- | The branch attached at the origin, in its own role, drawn exactly,
-- | or the first failure in tree order to lay it out.
branchFragment ∷ Style → Branch → Either LayoutFailure Fragment
branchFragment style branch =
  branchAt (Exact []) style branchRole origin branch
  where
  origin = Point { x: fromInt 0, y: fromInt 0 }

-- | A slot on the clause's baseline, its line's left end at the origin,
-- | each branch in its own role, drawn exactly.
slotFragment ∷ Style → Slot → Either LayoutFailure Fragment
slotFragment style slot =
  _.fragment <$> slotAt (Exact []) style branchRole origin slot
  where
  origin = Point { x: fromInt 0, y: fromInt 0 }

-- | A slot whose line's left end is the point, each branch in the role
-- | the function gives it, at its share of the precision given: measured
-- | with its line at the point's height, then moved along x.
slotAt
  ∷ Precision
  → Style
  → (Branch → Role)
  → Point
  → Slot
  → Either LayoutFailure SlotParts
slotAt precision style roleOf (Point point) slot =
  moved <$> slotFragmentWith branches style point.y slot
  where
  precisions = branchPrecisions precision slot.branches
  measure attachment index = branchAt (precisionAt precisions index) style
    roleOf
    attachment
  branches = { measure, roleOf }
  moved parts =
    { fragment: shift point.x parts.fragment
    , words: shift point.x parts.words
    , branches: map (shift point.x) parts.branches
    }

-- | A branch at the top of a slot, under the slot's words, in the role
-- | the function gives it.
branchAt
  ∷ Precision
  → Style
  → (Branch → Role)
  → Point
  → Branch
  → Either LayoutFailure Fragment
branchAt precision style roleOf attachment branch =
  hang precision style hanging branch
  where
  hanging = { attachment, role: roleOf branch, support: UnderWords }

-- | Any branch, hung as told, at the precision given; a phrase's
-- | object's branches in the phrase's role.
hang ∷ Precision → Style → Hanging → Branch → Either LayoutFailure Fragment
hang precision style hanging branch = case branch of
  Slant slant → hungSlant (hang unhinted style) style hanging slant
  Phrase phrase → hungPhrase measures style hanging phrase
  where
  unhinted = withoutSteps precision
  measures = { hang: hang unhinted style, slotAt: objectAt, precision }
  objectAt within role = slotAt within style (const role)

-- | The precision with no steps found: rough, or exact from a search of
-- | its own; what a slant's dependents and a phrase's adverbs, which take
-- | no share of the steps, are measured at.
withoutSteps ∷ Precision → Precision
withoutSteps precision = case precision of
  Rough → Rough
  Exact _ → Exact []
