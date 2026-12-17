-- | Compose the recursive measurements of slots, slants, phrases and
-- | forks. Relatives and conjuncts pass their own line roles to their parts. A
-- | branch at the top of a baseline's slot hangs in its own role; one
-- | hanging from another, or from a phrase's horizontal, in the role of
-- | what it hangs from (P2-T03 ruling 3), each with a `Within`.
module Features.Layout.Branch
  ( branchFragment
  , slotFragment
  , partFragment
  , conjunctHang
  , conjunctPrepared
  , nestedCoordination
  , measuresOf
  ) where

import Prelude

import Data.Either (Either)
import Data.Maybe (Maybe(..))
import Domain.Diagram
  ( Baseline
  , Branch(..)
  , CoordinationBranch
  , Fork
  , Part(..)
  , Role
  , Slot
  )
import Domain.Diagram.Appositive (slotBranches)
import Domain.Fragment (Fragment, shift)
import Domain.Geometry (Point(..), Units, fromInt)
import Features.Layout.Apposed (SlotMeasures)
import Features.Layout.Coordination (DepthRule(..), hungCoordination)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Fork (ForkParts)
import Features.Layout.ForkPlaced as ForkPlaced
import Features.Layout.Parts as Parts
import Features.Layout.Hanging (Hanging, branchRole, hungSlant)
import Features.Layout.Leg (Support(..))
import Features.Layout.ClauseLevel (dependentClause)
import Features.Layout.Line (Measured, lineOf)
import Features.Layout.Lowering
  ( HangConjunct
  , Lowering
  , PrepareConjunct
  , unlowered
  )
import Features.Layout.Phrase (Measures, hungPhrase, preparedPhrase)
import Features.Layout.PortFloor (clausePort, portBelow)
import Features.Layout.Precision
  ( Precision
  , branchPrecisions
  , precisionAt
  , withoutSteps
  )
import Features.Layout.Slot (SlotParts, slotFragmentWith)
import Features.Layout.Style (Style)
import Features.Layout.Within
  ( Within
  , atPrecision
  , atTop
  , conjunctPrecision
  , nestedIn
  , sharesOf
  , topOf
  )

origin ∷ Point
origin = Point { x: fromInt 0, y: fromInt 0 }

-- | The branch attached at the origin, in its own role, drawn exactly,
-- | or the first failure in tree order to lay it out.
branchFragment ∷ Style → Branch → Either LayoutFailure Fragment
branchFragment style = branchAt (topOf style) branchRole origin

-- | A slot on the clause's baseline, measured as the part it is there, a
-- | compound appositive's fork and parentheses included (`partFragment`).
slotFragment ∷ Style → Slot → Either LayoutFailure Fragment
slotFragment style slot = _.fragment <$> partMeasured (topOf style) branchRole
  (Plain slot)

-- | A part on the clause's baseline, its line's left end at the origin,
-- | each branch in its own role, drawn exactly, with the stretches of the
-- | line it leaves undrawn.
partFragment ∷ Style → Role → Part → Either LayoutFailure Measured
partFragment style role = partMeasured ((topOf style) { lineRole = role })
  branchRole

-- | A conjunct hung afresh for the exact scan (owner ruling R2).
conjunctHang ∷ Precision → Style → HangConjunct
conjunctHang precision style _ below =
  hangBelow below (atTop precision style)

-- | A coordination nested in a phrase's object, hung as told at the
-- | precision given, each phrase among it below all to its right.
nestedCoordination
  ∷ Precision
  → Style
  → Hanging
  → CoordinationBranch
  → Either LayoutFailure Fragment
nestedCoordination precision style hanging coordination =
  hangBelow Nothing ((atTop precision style) { rule = BelowAll }) hanging
    (Coordination coordination)

-- | Each conjunct of a coordination at the top of a clause made ready.
conjunctPrepared ∷ Precision → Style → PrepareConjunct
conjunctPrepared precision style = preparedIn (atTop precision style) []

-- | How a phrase measures its parts: its adverbs with no steps given,
-- | its object's branches in the phrase's role, lowered as asked, if it
-- | is; a coordination in its object, at any depth, hung below all to
-- | its right (owner ruling R1 of the P2-T04b continuation).
measuresOf ∷ Within → Maybe Lowering → Measures
measuresOf within below =
  { hang: hangBelow Nothing unhinted
  , slotAt: objectAt
  , precision: within.precision
  , below
  }
  where
  unhinted = atPrecision within (withoutSteps within.precision)
  objectAt precision role =
    partAt ((nestedIn within precision) { lineRole = role }) (const role)

-- | Each conjunct of a coordination made ready, given each conjunct's
-- | share of the steps (`Features.Layout.Within`): a phrase settled once
-- | and hung at each step tried with its objects kept (R2), any other
-- | hung once.
preparedIn ∷ Within → Array Precision → PrepareConjunct
preparedIn within shares index hanging branch = case branch of
  Phrase phrase → preparedPhrase measures within.style hanging phrase
  _ → hungOnce branch
  where
  conjunct = atPrecision within (conjunctPrecision within shares index)
  measures = measuresOf conjunct Nothing
  hungOnce other = unlowered <$> hangBelow Nothing conjunct hanging other

-- | A part on a line at y = 0 from the origin (`Features.Layout.Parts`).
partMeasured
  ∷ Within → (Branch → Role) → Part → Either LayoutFailure Measured
partMeasured within roleOf part =
  Parts.partMeasured (slotMeasures within roleOf) part

-- | A part on a line at the height given from x = 0.
partMeasuredAt
  ∷ Within → (Branch → Role) → Units → Part → Either LayoutFailure Measured
partMeasuredAt within roleOf height part =
  Parts.partMeasuredAt (slotMeasures within roleOf) height part

-- | A part whose line's left end is the point, as a slot's parts.
partAt
  ∷ Within → (Branch → Role) → Point → Part → Either LayoutFailure SlotParts
partAt within roleOf at part = Parts.partAt (slotMeasures within roleOf) at
  part

-- | How a slot's noun and a fork are measured, each branch in the role
-- | the function gives it.
slotMeasures ∷ Within → (Branch → Role) → SlotMeasures
slotMeasures within roleOf =
  { noun: slotAt within roleOf
  , fork: forkThere
  , precision: within.precision
  , style: within.style
  }
  where
  forkThere precision = forkAt (atPrecision within precision) roleOf

-- | A fork with its apex at the given height and its branches in the
-- | role the caller supplies.
forkAt
  ∷ Within → (Branch → Role) → Units → Fork → Either LayoutFailure ForkParts
forkAt within roleOf height fork =
  ForkPlaced.forkAt recursion within.precision within.style height fork
  where
  recursion = { part, partAt: partThere, branch, roleOf }
  onFork precision = (atPrecision within precision) { lineRole = fork.role }
  part precision = partMeasured (onFork precision) roleOf
  partThere precision = partMeasuredAt (onFork precision) roleOf
  branch precision = branchAt (onFork precision) roleOf

-- | A slot measured at its line's height, then moved along x.
slotAt
  ∷ Within → (Branch → Role) → Point → Slot → Either LayoutFailure SlotParts
slotAt within roleOf (Point point) slot =
  moved <$> slotFragmentWith branches within.style point.y slot
  where
  precisions = branchPrecisions within.precision (slotBranches slot)
  measure attachment index =
    branchAt (atPrecision within (precisionAt precisions index)) roleOf
      attachment
  branches =
    { measure
    , roleOf
    , lineRole: within.lineRole
    , clause: relativeClauseAt within.style
    }
  moved parts =
    { fragment: shift point.x parts.fragment
    , words: shift point.x parts.words
    , branches: map (shift point.x) parts.branches
    }

-- | A relative clause measured as the sentence's clause is, then made its
-- | own level by its port's kind (`Features.Layout.ClauseLevel`).
relativeClauseAt ∷ Style → Baseline → Either LayoutFailure Fragment
relativeClauseAt style baseline =
  dependentClause style baseline.role (clausePort baseline) beneath
  where
  beneath floor = lineOf style baseline.role
    (const (partMeasured (within floor) branchRole))
    baseline.first
    baseline.rest
  within floor = (topOf style) { portFloor = floor, lineRole = baseline.role }

-- | A branch at the top of a slot, under the slot's words, in the role
-- | the function gives it.
branchAt
  ∷ Within → (Branch → Role) → Point → Branch → Either LayoutFailure Fragment
branchAt within roleOf attachment branch =
  hangBelow Nothing within hanging branch
  where
  hanging =
    { attachment, role: roleOf branch, support: UnderWords within.lineRole }

-- | Any branch, hung as told, a phrase's object lowered as a coordination
-- | asks, if it does (P2-T04b ruling 4, R1), or beneath its clause's port
-- | floor (`Features.Layout.PortFloor`).
hangBelow
  ∷ Maybe Lowering → Within → Hanging → Branch → Either LayoutFailure Fragment
hangBelow below within hanging branch = case branch of
  Slant slant → hungSlant (hangBelow Nothing unhinted) within.style hanging
    slant
  Phrase phrase → hungPhrase (phraseMeasures phrase) within.style hanging
    phrase
  Coordination coordination → coordinationHung within hanging coordination
  where
  unhinted = atPrecision within (withoutSteps within.precision)
  phraseMeasures phrase =
    measuresOf within (portBelow within.portFloor phrase below)

-- | A coordination hung as told, each conjunct made ready with its share
-- | of the steps.
coordinationHung
  ∷ Within → Hanging → CoordinationBranch → Either LayoutFailure Fragment
coordinationHung within hanging coordination =
  hungCoordination within.rule prepared within.style hanging coordination
  where
  prepared = preparedIn within (sharesOf within coordination)
