-- | Joined modifiers' conjuncts where the rule is `BelowAll`
-- | (`Features.Layout.Coordination`): a phrase's depth there depends only
-- | on the conjuncts to its right, never on the gaps. So each conjunct
-- | before the last is made ready and hung exactly once, from the last to
-- | the first, before the gaps are worked out: a phrase with its object a
-- | band below the lowest point of those to its right, any other as it
-- | hangs. The gaps' clearances are measured against these fragments and
-- | the same fragments are placed, so that nothing is prepared or
-- | measured twice (coordinator's rulings R24 and R25, 2026-12-27).
module Features.Layout.CoordinationBelowAll
  ( hungBelowAll
  , placedBelowAll
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Either (Either)
import Data.Foldable (foldM, foldl)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Branch(..))
import Domain.Fragment (Fragment)
import Domain.Geometry (Units)
import Features.Layout.CoordinationDraw (Placement)
import Features.Layout.CoordinationRow
  ( bandBelow
  , bottomOf
  , placedBefore
  , rebased
  , startedWith
  )
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Hanging (Hanging)
import Features.Layout.Lowering (Lowering(..), PrepareConjunct)
import Features.Layout.ObjectCache (noObjects)
import Features.Layout.Style (Style)

-- | The conjuncts hung so far, from the leftmost, and the lowest point of
-- | them and of the last.
type Hung = { fragments ∷ Array Fragment, bottom ∷ Units }

-- | The conjuncts before the last, in order, each made ready once and hung
-- | from the hanging given, from the last to the first: a phrase with its
-- | object a band below the lowest point of the last and of those hung
-- | before it, any other lowered nowhere.
hungBelowAll
  ∷ PrepareConjunct
  → Style
  → Hanging
  → Fragment
  → Array Branch
  → Either LayoutFailure (Array Fragment)
hungBelowAll prepare style hanging last earlier =
  _.fragments <$> foldM (hungNext prepare style hanging) started
    (Array.reverse (Array.mapWithIndex { index: _, branch: _ } earlier))
  where
  started = { fragments: [], bottom: bottomOf last }

-- | The conjuncts placed from the last to the first, each as far right as
-- | lets the gap after it be the width given, then all moved so that the
-- | first hangs from the coordination's attachment.
placedBelowAll
  ∷ Style → Units → Fragment → Array Fragment → NonEmptyArray Placement
placedBelowAll style width last earlier = rebased
  (foldl placedNext (startedWith last) (Array.reverse earlier)).rows
  where
  placedNext placed fragment = placedBefore style placed width fragment

-- | The next conjunct to the left made ready and hung, once, before those
-- | hung so far.
hungNext
  ∷ PrepareConjunct
  → Style
  → Hanging
  → Hung
  → { index ∷ Int, branch ∷ Branch }
  → Either LayoutFailure Hung
hungNext prepare style hanging hung next = do
  ready ← prepare next.index hanging next.branch
  kept ← ready.hang (loweringOf style hung.bottom next.branch) noObjects
  pure
    { fragments: Array.cons kept.value hung.fragments
    , bottom: max hung.bottom (bottomOf kept.value)
    }

-- | How a conjunct is lowered, given the lowest point of those to its
-- | right: a phrase with its object a band below it, any other nowhere.
loweringOf ∷ Style → Units → Branch → Maybe Lowering
loweringOf style bottom = case _ of
  Phrase _ → Just beneath
  _ → Nothing
  where
  beneath = Beneath (bandBelow style bottom)
