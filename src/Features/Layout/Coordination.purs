-- | Coordinated modifiers measured as one fragment hanging where it is
-- | told (notation reference 2.13; P2-T04b rulings 2 to 4; HL p. 39, *Key*
-- | p. 45). Each conjunct hangs on its own slant, side by side in order;
-- | one dashed line crosses from the first slant to the last a little
-- | below the line, each gap's label written upright above it between
-- | that gap's two slants (`Features.Layout.CoordinationSpacing` derives
-- | every depth and the least width of each gap).
-- |
-- | Each conjunct is hung, by the function the caller passes, from the
-- | point where its slant meets the lattice at the dashed line's depth,
-- | exactly as it would hang from a line there, and its slant above that
-- | point is drawn as a stroke of its own. The conjuncts are placed from
-- | the last to the first. Each stands as far right as lets the gap after
-- | it be the width its label needs and its extent end an em / 16 before
-- | theirs in every band both occupy: Kennedy's fit ("Drawing Trees",
-- | 1996), taken from the right.
-- |
-- | A phrase's object sits as high as its actual crossings allow (owner
-- | ruling R1, review rounds 1 to 3): the phrase hangs at its own step
-- | if so placed its extent clears theirs at the gap's least width, and
-- | otherwise at the first step of its junction after that at which it
-- | does, every step tried in turn (`Features.Layout.CoordinationDepth`),
-- | so that it passes below the next conjunct's slant, as Reed and
-- | Kellogg draw it (C14), only where it would cross it. The scan ends,
-- | at the latest, where the object lies a band and an em / 16 below the
-- | lowest point of everything placed to its right, so that no band it
-- | occupies is one of theirs; should no step before stand clear, the fit
-- | widens the gap, and the phrase hangs at the first step at which it
-- | clears at the width so settled. Each conjunct is made ready once by
-- | the function the caller passes, and a phrase is then hung at each
-- | step tried with the objects it has measured kept (owner ruling R2).
-- |
-- | That scan is for a coordination hanging from a clause's line or a
-- | slot at its top. One nested in a prepositional phrase's object, at
-- | any depth, hangs each phrase's object at the scan's bound, below
-- | everything placed to its right taken as one column, and scans
-- | nothing (owner ruling R1 of the continuation, 2026-12-03): a scan
-- | inside every step of an enclosing scan costs a power of the band
-- | period in the nesting depth. Every drawing stays clear; only its
-- | tightness differs.
module Features.Layout.Coordination
  ( DepthRule(..)
  , hungCoordination
  ) where

import Prelude

import Domain.Slope (modifierDimensions)

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Foldable (foldM)
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Domain.Diagram (Branch(..), CoordinationBranch)
import Domain.Fragment (Fragment)
import Domain.Geometry (Offset(..), Units, displace, negateUnits, times)
import Features.Layout.CoordinationDepth (clearestPhrase)
import Features.Layout.CoordinationDraw
  ( Gap
  , Placement
  , drawnCoordination
  )
import Features.Layout.CoordinationRow
  ( Placed
  , belowAll
  , gapAtLeast
  , gapUsed
  , placedBefore
  , rebased
  , startedWith
  )
import Features.Layout.CoordinationSpacing
  ( Margins
  , gapWidth
  , hangingSteps
  , lineDepth
  , marginsOf
  )
import Features.Layout.Failure (LayoutFailure, measured)
import Features.Layout.SlantSpacing (Support(..))
import Features.Layout.Hanging (Hanging)
import Features.Layout.Lowering
  ( Lowerable
  , Lowering(..)
  , PrepareConjunct
  )
import Features.Layout.ObjectCache (noObjects)
import Features.Layout.Style (Style, sizeOf)

-- | How a coordination hangs each phrase among its conjuncts: as high as
-- | it stands clear, every step of its junction tried in turn, or below
-- | everything placed to its right, nothing scanned.
data DepthRule = LeastClear | BelowAll

-- | How the conjuncts are placed: the coordination's rule for a phrase's
-- | depth, how each is made ready, and the style.
type Placing =
  { rule ∷ DepthRule, prepare ∷ PrepareConjunct, style ∷ Style }

-- | A conjunct still to place: its index, the branch, and the width of
-- | the gap after it.
type Next = { index ∷ Int, branch ∷ Branch, width ∷ Units }

-- | The coordination, in the role it hangs in, or the first failure, in
-- | tree order, to measure a label or lay out a conjunct.
hungCoordination
  ∷ DepthRule
  → PrepareConjunct
  → Style
  → Hanging
  → CoordinationBranch
  → Either LayoutFailure Fragment
hungCoordination rule prepare style hanging coordination = do
  gaps ← traverse (gapOf style margins) joiners
  rows ← placedRows { rule, prepare, style } (hungBelow margins hanging)
    conjuncts
    gaps
  drawnCoordination style frame gaps rows
  where
  margins = marginsOf style hanging.role coordination.joinerRole
  frame = { hanging, margins, joinerRole: coordination.joinerRole }
  joiners = map _.joiner (NonEmptyArray.toArray coordination.rest)
  conjuncts = NonEmptyArray.cons coordination.first
    (map _.branch coordination.rest)

-- | Where each conjunct hangs from before it is placed: the coordination's
-- | attachment moved down the slant to the dashed line's lattice point.
hungBelow ∷ Margins → Hanging → Hanging
hungBelow margins hanging =
  hanging
    { attachment = displace hanging.attachment offset
    , support = UnderDash edge
    }
  where
  offset@(Offset point) = stepsDown (hangingSteps margins)
  edge = lineDepth margins <> margins.halfConnector <> negateUnits point.y

-- | A gap's label measured, and the least width it needs.
gapOf ∷ Style → Margins → String → Either LayoutFailure Gap
gapOf style margins text = gapWith <$> measured (sizeOf style text)
  where
  gapWith size = { text, size, width: gapWidth margins size.advance }

-- | Each conjunct hung and placed, the last first, then moved so that
-- | the first hangs from the coordination's attachment.
placedRows
  ∷ Placing
  → Hanging
  → NonEmptyArray Branch
  → Array Gap
  → Either LayoutFailure (NonEmptyArray Placement)
placedRows placing hanging conjuncts gaps = do
  ready ← placing.prepare lastIndex hanging (NonEmptyArray.last conjuncts)
  last ← hungAsItIs ready
  placed ← foldM (placedNext placing hanging) (startedWith last)
    (Array.reverse earlier)
  pure (rebased placed.rows)
  where
  lastIndex = NonEmptyArray.length conjuncts - 1
  earlier = Array.zipWith nextOf
    (Array.mapWithIndex indexed (NonEmptyArray.init conjuncts))
    gaps
  indexed index branch = { index, branch }
  nextOf item gap =
    { index: item.index, branch: item.branch, width: gap.width }

-- | The next conjunct to the left hung, a phrase's object no lower than
-- | it must be, and placed before them.
placedNext ∷ Placing → Hanging → Placed → Next → Either LayoutFailure Placed
placedNext placing hanging placed next = do
  ready ← placing.prepare next.index hanging next.branch
  placedBefore placing.style placed next.width <$> hungNext ready
  where
  hungNext ready = case next.branch of
    Phrase _ → phraseBefore placing placed next.width ready
    _ → hungAsItIs ready

-- | A phrase hung before those placed by the coordination's rule: as
-- | high as it stands clear, or below them all.
phraseBefore
  ∷ Placing → Placed → Units → Lowerable → Either LayoutFailure Fragment
phraseBefore placing placed width ready = case placing.rule of
  LeastClear → clearestBefore placing.style placed width ready
  BelowAll → hungBeneath (belowAll placing.style placed) ready

-- | A conjunct hung where it hangs, lowered nowhere, nothing measured
-- | before.
hungAsItIs ∷ Lowerable → Either LayoutFailure Fragment
hungAsItIs ready = _.value <$> ready.hang Nothing noObjects

-- | A phrase hung as high as it stands clear of those placed at the gap's
-- | width used at placement, judged by their extents (owner ruling R1,
-- | `Features.Layout.CoordinationDepth`), and no lower than its object a
-- | band and an em / 16 below the lowest point of them all, where no band
-- | its object occupies is one of theirs.
clearestBefore
  ∷ Style → Placed → Units → Lowerable → Either LayoutFailure Fragment
clearestBefore style placed width ready = _.value <$> clearestPhrase
  { gapOf: gapUsed style placed width
  , atLeast: gapAtLeast style placed width
  }
  width
  (belowAll style placed)
  ready

-- | A phrase hung with its object an em / 16 below the depth, nothing
-- | measured before.
hungBeneath ∷ Units → Lowerable → Either LayoutFailure Fragment
hungBeneath depth ready =
  _.value <$> ready.hang (Just (Beneath depth)) noObjects

-- | `steps` steps along the slant.
stepsDown ∷ Units → Offset
stepsDown steps = Offset
  { x: times modifierDimensions.run steps
  , y: times modifierDimensions.fall steps
  }
