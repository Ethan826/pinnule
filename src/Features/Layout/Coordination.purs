-- | Joined modifiers measured as one fragment hanging where it is told,
-- | as the *Key* draws them (notation reference 2.13; G4b; *Key* pp. 33,
-- | 38, 44, 45). Each conjunct hangs on its own slant, side by side in
-- | order; one dashed line crosses from the first slant to the last about
-- | one and a half tall letters below the line, each gap's conjunction
-- | standing on it between that gap's two slants
-- | (`Features.Layout.CoordinationSpacing` derives the depths,
-- | `Features.Layout.CoordinationGaps` the gaps).
-- |
-- | The last conjunct is hung first, from the line itself, exactly as it
-- | would hang if it were not joined, with the support it is given, so
-- | that it starts its word where an unjoined one would, beside a
-- | subject's divider too (G4c); its slant is one stroke through the
-- | dashed line. A slant that would not reach the dashed line's lower edge
-- | is hung again reaching the first lattice step at or below it, a
-- | phrase at the first step of its junction there, before anything is
-- | fitted to it. Every other conjunct is hung, by the function the
-- | caller passes, from the point where its slant meets the lattice at or
-- | below the dashed line, exactly as it would hang from a line there,
-- | and its slant above that point is drawn as a stroke of its own. So is
-- | a last conjunct whose own word has a modifier (owner's ruling R13,
-- | `Features.Layout.CoordinationHanging`).
-- |
-- | The conjuncts are placed from the last to the first. Each stands as
-- | far right as lets the gap after it be the group's width and its
-- | extent end an em / 16 before theirs in every band both occupy:
-- | Kennedy's fit ("Drawing Trees", 1996), taken from the right.
-- |
-- | A phrase's object sits as high as its actual crossings allow (owner
-- | ruling R1, P2-T04b review rounds 1 to 3): the phrase hangs at its own
-- | step if so placed its extent clears theirs at the gap's width, and
-- | otherwise at the first step of its junction after that at which it
-- | does, every step tried in turn (`Features.Layout.CoordinationDepth`).
-- | A phrase hung higher with a wider gap after it then takes that
-- | hanging's place where the fall of its junction plus the gap is less;
-- | on a tie the scan's hanging stays (G4e,
-- | `Features.Layout.CoordinationTrade`).
-- | The scan ends, at the latest, where the object lies a band and an
-- | em / 16 below the lowest point of everything placed to its right.
-- | Each conjunct is made ready once by the function the caller passes,
-- | and a phrase is then hung at each step tried with the objects it has
-- | measured kept (owner ruling R2). A conjunct hung for a descending
-- | label's clearance is placed from that hanging, its objects kept, and
-- | is neither made ready nor measured again (ruling R24).
-- |
-- | Where the rule is `BelowAll`, a phrase's depth depends only on the
-- | conjuncts to its right, so every conjunct before the last is hung
-- | once, from the last to the first, before the gaps are worked out, and
-- | those same fragments are measured against and placed
-- | (`Features.Layout.CoordinationBelowAll`, ruling R25).
-- |
-- | That scan is for a coordination hanging from a clause's line or a
-- | slot at its top. One nested in a prepositional phrase's object, at
-- | any depth, hangs each phrase's object at the scan's bound and scans
-- | nothing (owner ruling R1 of the continuation, 2026-12-03).
module Features.Layout.Coordination
  ( module Features.Layout.CoordinationRule
  , hungCoordination
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Maybe (Maybe(..), maybe)
import Data.Traversable (traverse)
import Data.TraversableWithIndex (traverseWithIndex)
import Domain.Diagram (Branch, CoordinationBranch)
import Domain.Fragment (Fragment)
import Domain.Geometry (Units)
import Features.Layout.CoordinationBelowAll (hungBelowAll, placedBelowAll)
import Features.Layout.CoordinationDraw (Placement, drawnCoordination)
import Features.Layout.CoordinationGaps (Gap, descends, gapOf, sharedWidth)
import Features.Layout.CoordinationHanging
  ( Prepared
  , hungBelow
  , hungLast
  , lastHangsBelow
  , preparedUnlowered
  )
import Features.Layout.CoordinationPlacing (placedRows)
import Features.Layout.CoordinationRule (DepthRule(..))
import Features.Layout.CoordinationSpacing (Margins, marginsOf)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.ForkLabels (Label)
import Features.Layout.ForkWritten (labelOf)
import Features.Layout.Hanging (Hanging)
import Features.Layout.Lowering (PrepareConjunct)
import Features.Layout.Style (Style)

-- | A group being laid out: how each conjunct is made ready, the style,
-- | the dashed line's margins, where the group hangs, its conjuncts and
-- | labels, and the last conjunct, already hung.
type Group =
  { prepare ∷ PrepareConjunct
  , style ∷ Style
  , margins ∷ Margins
  , hanging ∷ Hanging
  , conjuncts ∷ NonEmptyArray Branch
  , labels ∷ Array Label
  , last ∷ Fragment
  }

-- | Each gap, and each conjunct placed.
type Rows = { gaps ∷ Array Gap, rows ∷ NonEmptyArray Placement }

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
  labels ← traverse (labelOf style true) joiners
  last ← hungLast prepare style margins hanging lastIndex
    (NonEmptyArray.last conjuncts)
  let
    group =
      { prepare, style, margins, hanging, conjuncts, labels, last }
  placed ← case rule of
    BelowAll → belowAllRows group
    LeastClear → leastClearRows group
  drawnCoordination style frame placed.gaps placed.rows
  where
  margins = marginsOf style hanging.support hanging.role
    coordination.joinerRole
  frame =
    { hanging
    , margins
    , joinerRole: coordination.joinerRole
    , lastBelow: lastHangsBelow (NonEmptyArray.last conjuncts)
    }
  joiners = map _.joiner (NonEmptyArray.toArray coordination.rest)
  conjuncts = NonEmptyArray.cons coordination.first
    (map _.branch coordination.rest)
  lastIndex = NonEmptyArray.length conjuncts - 1

-- | Where the rule is `BelowAll`: every conjunct before the last hung
-- | once, from the last to the first, the gaps cleared of those beside a
-- | label that descends, and those same fragments placed (ruling R25).
belowAllRows ∷ Group → Either LayoutFailure Rows
belowAllRows group = do
  earlier ← hungBelowAll group.prepare group.style (belowOf group)
    group.last
    (NonEmptyArray.init group.conjuncts)
  let
    gaps = gapsBeside group
      (Array.mapWithIndex (besideOnly group.labels) earlier)
  pure
    { gaps
    , rows: placedBelowAll group.style (widthOf group gaps) group.last
        earlier
    }

-- | Where the rule is `LeastClear`: a conjunct beside a label that
-- | descends hung for its clearance, and each placed from that hanging
-- | (ruling R24).
leastClearRows ∷ Group → Either LayoutFailure Rows
leastClearRows group = do
  earlier ← traverseWithIndex
    (hungForGaps group.prepare (belowOf group) group.labels)
    (NonEmptyArray.init group.conjuncts)
  let gaps = gapsBeside group (map (map _.kept.value) earlier)
  rows ← placedRows { prepare: group.prepare, style: group.style }
    (belowOf group)
    { conjuncts: group.conjuncts
    , prepared: earlier
    , width: widthOf group gaps
    , last: group.last
    }
  pure { gaps, rows }

-- | The conjunct, if a label beside it descends, so that the label is
-- | cleared of it (step 4, b); nothing otherwise.
besideOnly ∷ Array Label → Int → Fragment → Maybe Fragment
besideOnly labels index fragment
  | besideDescending labels index = Just fragment
  | otherwise = Nothing

-- | Each label's gap, cleared of the conjuncts given before the last and
-- | always of the last.
gapsBeside ∷ Group → Array (Maybe Fragment) → Array Gap
gapsBeside group earlier = Array.mapWithIndex gapAt group.labels
  where
  lastIndex = NonEmptyArray.length group.conjuncts - 1
  gapAt index = gapOf group.style group.margins group.hanging.attachment
    (neighborsOf earlier group.last lastIndex index)

-- | Where each conjunct before the last hangs from.
belowOf ∷ Group → Hanging
belowOf group = hungBelow group.margins group.hanging

-- | The width every gap of the group is given.
widthOf ∷ Group → Array Gap → Units
widthOf group = sharedWidth group.style group.hanging.role

-- | A conjunct before the last made ready and hung where it hangs below
-- | the dashed line, if a label beside it descends, so that the label can
-- | be cleared of it (G4b step 4, b); nothing otherwise. Its placement
-- | starts from what this hanging gave (ruling R24).
hungForGaps
  ∷ PrepareConjunct
  → Hanging
  → Array Label
  → Int
  → Branch
  → Either LayoutFailure (Maybe Prepared)
hungForGaps prepare below labels index branch =
  if besideDescending labels index then hungThere unit else pure Nothing
  where
  -- A function, so that a conjunct no label needs is never hung here:
  -- a `where` value is computed on every call.
  hungThere _ = Just <$> preparedUnlowered prepare below index branch

-- | Whether a gap beside the conjunct at the index has a label that
-- | descends: the gap after it, or the one before.
besideDescending ∷ Array Label → Int → Boolean
besideDescending labels index =
  descendsAt index || descendsAt (index - 1)
  where
  descendsAt at = maybe false descends (Array.index labels at)

-- | The conjuncts the gap at the index must clear beside the slants:
-- | those hung for it before the last, and always the last.
neighborsOf
  ∷ Array (Maybe Fragment)
  → Fragment
  → Int
  → Int
  → { left ∷ Maybe Fragment, right ∷ Maybe Fragment }
neighborsOf earlier last lastIndex index =
  { left: hungAt earlier index
  , right: if next == lastIndex then Just last else hungAt earlier next
  }
  where
  next = index + 1

-- | The conjunct at the index, if it was hung for a gap.
hungAt ∷ Array (Maybe Fragment) → Int → Maybe Fragment
hungAt earlier index = join (Array.index earlier index)
