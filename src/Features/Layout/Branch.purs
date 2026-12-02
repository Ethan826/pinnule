-- | Where every kind of branch, the slot and the fork meet. A slot
-- | measures its branches (`Features.Layout.Slot`), a slant hangs its
-- | dependents (`Features.Layout.Hanging`), a phrase hangs its adverbs and
-- | measures its object as a part (`Features.Layout.Phrase`), and a fork
-- | measures its conjuncts as lines and hangs its shared modifiers
-- | (`Features.Layout.Fork`); each of those modules takes the measuring it
-- | needs as a function, and this one ties them together, so that a
-- | phrase inside a phrase's object or a fork inside a conjunct, to any
-- | depth, is measured by the same rules as one under a baseline. A
-- | branch at the top of a baseline's slot hangs in its own role under the
-- | slot's words; one hanging from another, or from a phrase's
-- | horizontal, hangs in the role of what it hangs from (P2-T03 ruling 3).
module Features.Layout.Branch
  ( branchFragment
  , slotFragment
  , partFragment
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Maybe (fromMaybe)
import Domain.Diagram (Branch(..), Fork, Part(..), Role, Slot)
import Domain.Fragment (Fragment, shift)
import Domain.Geometry (Offset(..), Point(..), fromInt)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Fork (ForkParts, forkParts)
import Features.Layout.Hanging (Hanging, branchRole, hungSlant)
import Features.Layout.Leg (Support(..))
import Features.Layout.Line (Measured, lineOf)
import Features.Layout.Phrase (hungPhrase)
import Features.Layout.Precision
  ( Precision(..)
  , branchPrecisions
  , forkPrecisions
  , precisionAt
  , withoutSteps
  )
import Features.Layout.Slot (SlotParts, movedSlot, slotFragmentWith)
import Features.Layout.Style (Style)

origin ∷ Point
origin = Point { x: fromInt 0, y: fromInt 0 }

-- | The branch attached at the origin, in its own role, drawn exactly,
-- | or the first failure in tree order to lay it out.
branchFragment ∷ Style → Branch → Either LayoutFailure Fragment
branchFragment style branch =
  branchAt (Exact []) style branchRole origin branch

-- | A slot on the clause's baseline, its line's left end at the origin,
-- | each branch in its own role, drawn exactly.
slotFragment ∷ Style → Slot → Either LayoutFailure Fragment
slotFragment style slot =
  _.fragment <$> slotAt (Exact []) style branchRole origin slot

-- | A part on the clause's baseline, its line's left end at the origin,
-- | each branch in its own role, drawn exactly, with the stretches of the
-- | line it leaves undrawn.
partFragment ∷ Style → Part → Either LayoutFailure Measured
partFragment style = partMeasured (Exact []) style branchRole

-- | A part on a line at y = 0 from the origin: a slot, or a fork.
partMeasured
  ∷ Precision → Style → (Branch → Role) → Part → Either LayoutFailure Measured
partMeasured precision style roleOf part = case part of
  Plain slot → slotLine precision style roleOf slot
  Forked fork → forkLine precision style roleOf fork

-- | A slot on a line at y = 0 from the origin, nothing left undrawn.
slotLine
  ∷ Precision → Style → (Branch → Role) → Slot → Either LayoutFailure Measured
slotLine precision style roleOf slot =
  plainMeasured <$> slotAt precision style roleOf origin slot

-- | A fork on a line at y = 0 from the origin.
forkLine
  ∷ Precision → Style → (Branch → Role) → Fork → Either LayoutFailure Measured
forkLine precision style roleOf fork =
  forkMeasured <$> forkAt precision style roleOf fork

-- | A part whose line's left end is the point, as a slot's parts: a
-- | slot measured there, or a fork measured at the origin and moved
-- | there, its extents built anew where it then stands.
partAt
  ∷ Precision
  → Style
  → (Branch → Role)
  → Point
  → Part
  → Either LayoutFailure SlotParts
partAt precision style roleOf at part = case part of
  Plain slot → slotAt precision style roleOf at slot
  Forked fork → forkMovedTo precision style roleOf at fork

-- | A fork measured at the origin and moved to the point.
forkMovedTo
  ∷ Precision
  → Style
  → (Branch → Role)
  → Point
  → Fork
  → Either LayoutFailure SlotParts
forkMovedTo precision style roleOf (Point point) fork =
  movedTo <$> forkAt precision style roleOf fork
  where
  movedTo found = movedSlot style (Offset point) found.parts

-- | A fork at the origin: each conjunct's line measured as a line of
-- | parts, each shared modifier hung from the merged segment, all in the
-- | role the function gives, each at its share of the precision's steps
-- | in the order the fork records them (`Features.Layout.Precision`).
forkAt
  ∷ Precision
  → Style
  → (Branch → Role)
  → Fork
  → Either LayoutFailure ForkParts
forkAt precision style roleOf fork = forkParts measures style fork
  where
  shares = forkPrecisions precision fork
  measures = { conjunct: conjunctLine, shared: sharedAt, roleOf }
  conjunctLine index conjunct = lineOf style
    (partAtShare (fromMaybe [] (Array.index shares.lines index)))
    (Plain conjunct.first)
    conjunct.rest
  partAtShare line index =
    partMeasured (precisionAt line index) style roleOf
  sharedAt attachment index =
    branchAt (precisionAt shares.shared index) style roleOf attachment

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
  objectAt within role = partAt within style (const role)

-- | A slot's measuring as a line's: its fragment, nothing undrawn.
plainMeasured ∷ SlotParts → Measured
plainMeasured parts = { fragment: parts.fragment, gaps: [] }

-- | A fork's measuring as a line's.
forkMeasured ∷ ForkParts → Measured
forkMeasured found = { fragment: found.parts.fragment, gaps: found.gaps }
