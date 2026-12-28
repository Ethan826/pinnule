-- | What a branch is measured with as layout descends the tree
-- | (`Features.Layout.Branch`): how the coordinations where it stands
-- | find their phrases' depths, the precision, the style, and where the
-- | word of the slot's last branch starts (G4c). A
-- | coordination hanging from a clause's line or a slot at its top scans
-- | for each phrase's least depth; within a phrase's object, at any
-- | depth, it hangs each below all to its right (owner ruling R1 of the
-- | P2-T04b continuation, 2026-12-03).
module Features.Layout.Within
  ( Within
  , topOf
  , atTop
  , nestedIn
  , asAsked
  , atPrecision
  , conjunctPrecision
  , sharesOf
  ) where

import Data.Maybe (Maybe(..))
import Domain.Diagram (CoordinationBranch, Role(..))
import Features.Layout.Coordination (DepthRule(..))
import Features.Layout.LineMeasure (Asked, Lowered, WordStart(..))
import Features.Layout.Lowering (Lowering)
import Features.Layout.PortFloor (PortRequest, initialRequest)
import Features.Layout.Precision
  ( Precision(..)
  , branchPrecisions
  , coordinationConjuncts
  , precisionAt
  , withoutSteps
  )
import Features.Layout.Style (Style)

-- | The coordinations' depth rule where a branch stands, the precision
-- | it is measured at, the style, and the requested depth and width of
-- | the phrase holding its clause's port (`Features.Layout.PortFloor`).
-- | `wordStart` is read only where a slot hangs its branches
-- | (`Features.Layout.BranchSlot`) and where one is hung from its words
-- | (`Features.Layout.Branch`); both pass it on as ordinary, so it never
-- | reaches below the slot's last branch. `lowered`, how far down the
-- | slot's branches are asked to hang (G4d), is read where the slot
-- | hangs them, which gives each its own `lowering`; the branch hung
-- | passes on neither.
type Within =
  { rule ∷ DepthRule
  , precision ∷ Precision
  , style ∷ Style
  , portRequest ∷ PortRequest
  , lineRole ∷ Role
  , wordStart ∷ WordStart
  , lowered ∷ Lowered
  , lowering ∷ Maybe Lowering
  }

-- | Measured exactly where coordinations scan.
topOf ∷ Style → Within
topOf = atTop (Exact [])

-- | Measured at the precision where coordinations scan.
atTop ∷ Precision → Style → Within
atTop precision style =
  { rule: LeastClear
  , precision
  , style
  , portRequest: initialRequest
  , lineRole: Primary
  , wordStart: OrdinaryStart
  , lowered: []
  , lowering: Nothing
  }

-- | Measured at the precision inside a phrase's object, where every
-- | coordination hangs its phrases below all to their right.
nestedIn ∷ Within → Precision → Within
nestedIn within precision = within { rule = BelowAll, precision = precision }

-- | Measured as a line asks: its last branch's word starting, and its
-- | branches hung, as told (G4c, G4d).
asAsked ∷ Within → Asked → Within
asAsked within asked =
  within { wordStart = asked.start, lowered = asked.lowered }

-- | Measured at the precision, the rule unchanged.
atPrecision ∷ Within → Precision → Within
atPrecision within precision = within { precision = precision }

-- | The precision a conjunct is measured at, given each conjunct's share
-- | of the steps. Where the coordination scans, none takes a share: a
-- | phrase among them searches at every step tried, so that all nested in
-- | it is measured where it is drawn (P2-T04b review round 3, F2). Below
-- | all, each takes its share, as any phrase nested in an object does,
-- | and is measured again in place where its junction moves
-- | (`Features.Layout.PhraseSearch`), so that each level of nesting is
-- | searched once roughly and measured once exactly.
conjunctPrecision ∷ Within → Array Precision → Int → Precision
conjunctPrecision within shares index = case within.rule of
  LeastClear → withoutSteps within.precision
  BelowAll → precisionAt shares index

-- | Each conjunct's share of the steps given for the coordination, in
-- | source order, the order its phrases' steps are recorded in.
sharesOf ∷ Within → CoordinationBranch → Array Precision
sharesOf within coordination =
  branchPrecisions within.precision (coordinationConjuncts coordination)
