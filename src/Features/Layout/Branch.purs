-- | Compose the recursive measurements of slots, slants, phrases and
-- | forks. Relatives and conjuncts pass their own line roles to their parts. A
-- | branch at the top of a baseline's slot hangs in its own role; one
-- | hanging from another, or from a phrase's horizontal, in the role of
-- | what it hangs from (P2-T03 ruling 3), each with a `Within`.
module Features.Layout.Branch
  ( branchFragment
  , slotFragment
  , partFragment
  , lineMeasure
  , measuresIn
  , conjunctHang
  , conjunctPrepared
  , nestedCoordination
  , measuresOf
  ) where

import Prelude

import Data.Either (Either)
import Data.Maybe (Maybe(..))
import Domain.Diagram
  ( Branch(..)
  , CoordinationBranch
  , Fork
  , Part(..)
  , Role
  , Slot
  )
import Domain.Fragment (Fragment)
import Domain.Geometry (Point(..), Units, fromInt)
import Features.Layout.Apposed (SlotMeasures)
import Features.Layout.BranchSlot (SlotMeasure, slotAt)
import Features.Layout.Coordination (DepthRule(..), hungCoordination)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Fork (ForkParts)
import Features.Layout.ForkPlaced as ForkPlaced
import Features.Layout.Parts as Parts
import Features.Layout.Hanging (Hanging, branchRole, hungSlantReaching)
import Features.Layout.Leg (Support(..))
import Features.Layout.Style (Style)
import Features.Layout.BranchReady (phraseReady)
import Features.Layout.Line (Measured, MeasurePart, WordStart(..))
import Features.Layout.LineMeasure (Way(..), ordinarily)
import Features.Layout.Lowering
  ( HangConjunct
  , Lowering
  , PrepareConjunct
  , eachTime
  , stepReach
  , unlowered
  )
import Features.Layout.Phrase (Measures, hungPhrase, preparedPhrase)
import Features.Layout.PortFloor (portBelow)
import Features.Layout.RelativeAt (relativeClauseWith)
import Features.Layout.Precision (Precision, withoutSteps)
import Features.Layout.Slot
  ( SlotParts
  , centeredSlotFragmentWith
  , slotFragmentWith
  )
import Features.Layout.Within
  ( Within
  , asAsked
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
partFragment style role = (lineMeasure style role).part ordinarily 0

-- | How a clause's line in the role given measures its parts, each on
-- | the line at y = 0 from the origin, its last branch's word starting
-- | and its phrases hung as the line asks (G4c, G4d), and makes them
-- | ready to hang.
lineMeasure ∷ Style → Role → MeasurePart
lineMeasure style role = measuresIn ((topOf style) { lineRole = role })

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

-- | A phrase's parts measured with its role and the port's request.
measuresOf ∷ Within → Maybe Lowering → Measures
measuresOf within below =
  { hang: hangBelow Nothing unhinted
  , slotAt: objectAt
  , precision: within.precision
  , below
  , portWidth: within.portRequest.width
  }
  where
  unhinted = atPrecision within (withoutSteps within.precision)
  objectAt precision role =
    partAt ((nestedIn within precision) { lineRole = role }) (const role)

-- | How a line measures its parts where the branches stand as given.
measuresIn ∷ Within → MeasurePart
measuresIn within =
  { part: measured, ready: const readied, way: Shortcuts }
  where
  readied = phraseReady measuresOf within branchRole
  measured asked _ = partMeasured (asAsked within asked) branchRole

-- | Each conjunct of a coordination made ready, given each conjunct's
-- | share of the steps (`Features.Layout.Within`): a phrase settled once
-- | and hung at each step tried with its objects kept (R2), a slant hung
-- | each time it is asked, as it is asked, any other hung once.
preparedIn ∷ Within → Array Precision → PrepareConjunct
preparedIn within shares index hanging branch = case branch of
  Phrase phrase → preparedPhrase measures within.style hanging phrase
  Slant _ → pure (eachTime reaching)
  _ → hungOnce branch
  where
  conjunct = atPrecision within (conjunctPrecision within shares index)
  measures = measuresOf conjunct Nothing
  hungOnce other = unlowered <$> hangBelow Nothing conjunct hanging other
  reaching lowering = hangBelow lowering conjunct hanging branch

-- | A part on a line at y = 0 from the origin (`Features.Layout.Parts`).
partMeasured
  ∷ Within → (Branch → Role) → Part → Either LayoutFailure Measured
partMeasured within roleOf part =
  Parts.partMeasured (slotMeasures centeredSlotFragmentWith within roleOf) part

-- | A part on a line at the height given from x = 0.
partMeasuredAt
  ∷ Within → (Branch → Role) → Units → Part → Either LayoutFailure Measured
partMeasuredAt within roleOf height part =
  Parts.partMeasuredAt (slotMeasures centeredSlotFragmentWith within roleOf)
    height
    part

-- | A part whose line's left end is the point, as a slot's parts.
partAt
  ∷ Within → (Branch → Role) → Point → Part → Either LayoutFailure SlotParts
partAt within roleOf at part =
  Parts.partAt (slotMeasures slotFragmentWith within roleOf) at part

-- | The caller supplies the slot's centering procedure.
-- | How a slot's noun and a fork are measured, each branch in the role
-- | the function gives it.
slotMeasures ∷ SlotMeasure → Within → (Branch → Role) → SlotMeasures
slotMeasures measureSlot within roleOf =
  { noun: slotAt measureSlot
      { branchAt, relativeClauseAt: relativeClauseWith measuresIn }
      within
      roleOf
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
  recursion = { part, partAt: partThere, ready, branch, roleOf }
  onFork precision = (atPrecision within precision)
    { lineRole = fork.role, wordStart = OrdinaryStart, lowered = [] }
  startingAs asked precision = asAsked (onFork precision) asked
  part asked precision = partMeasured (startingAs asked precision) roleOf
  partThere asked precision =
    partMeasuredAt (startingAs asked precision) roleOf
  ready precision = phraseReady measuresOf (onFork precision) roleOf
  branch precision = branchAt (onFork precision) roleOf

-- | A branch under a slot's words, in the supplied role, its word
-- | starting as the slot asks (G4c), hung as far down as the slot asks
-- | (G4d); what hangs from it measured as usual.
branchAt
  ∷ Within → (Branch → Role) → Point → Branch → Either LayoutFailure Fragment
branchAt within roleOf attachment branch = hangBelow within.lowering
  (within { wordStart = OrdinaryStart, lowering = Nothing })
  hanging
  branch
  where
  hanging = { attachment, role: roleOf branch, support }
  support = case within.wordStart of
    OrdinaryStart → UnderWords within.lineRole
    LoweredStart → BesideDivider within.lineRole

-- | Any branch, hung as told, a phrase's object lowered and a slant
-- | reaching as a coordination asks (P2-T04b ruling 4, R1; G4b), or a
-- | phrase beneath its clause's port floor (`Features.Layout.PortFloor`).
hangBelow
  ∷ Maybe Lowering → Within → Hanging → Branch → Either LayoutFailure Fragment
hangBelow below within hanging branch = case branch of
  Slant slant → hungSlantReaching dependent within.style reach hanging slant
  Phrase phrase → hungPhrase (phraseMeasures phrase) within.style hanging
    phrase
  Coordination coordination → coordinationHung within hanging coordination
  where
  unhinted = atPrecision within (withoutSteps within.precision)
  dependent = hangBelow Nothing unhinted
  reach = stepReach below
  phraseMeasures phrase =
    measuresOf within (portBelow within.portRequest.floor phrase below)

-- | A coordination hung as told, each conjunct made ready with its share
-- | of the steps.
coordinationHung
  ∷ Within → Hanging → CoordinationBranch → Either LayoutFailure Fragment
coordinationHung within hanging coordination =
  hungCoordination within.rule prepared within.style hanging coordination
  where
  prepared = preparedIn within (sharesOf within coordination)
