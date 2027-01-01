-- | Joined modifiers' conjuncts placed from the last to the first where
-- | the rule is `LeastClear` (`Features.Layout.Coordination`): the last as
-- | it was hung, then each before it hung below the dashed line, a
-- | phrase's object as high as it stands clear, and placed as far right
-- | as lets the gap after it be the group's width
-- | (`Features.Layout.CoordinationRow`). One already hung there for a
-- | label's clearance is placed from that hanging, neither made ready nor
-- | measured again (ruling R24). Where the rule is `BelowAll`,
-- | `Features.Layout.CoordinationBelowAll` places them.
module Features.Layout.CoordinationPlacing
  ( Placing
  , placedRows
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Foldable (foldM)
import Data.Maybe (Maybe(..), maybe')
import Domain.Diagram (Branch(..))
import Domain.Fragment (Fragment)
import Domain.Geometry (Units)
import Features.Layout.CoordinationTrade (tradedPhrase)
import Features.Layout.CoordinationDraw (Placement)
import Features.Layout.CoordinationHanging (Prepared)
import Features.Layout.CoordinationRow
  ( Placed
  , belowAll
  , gapAtLeast
  , gapUsed
  , placedBefore
  , rebased
  , startedWith
  )
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Hanging (Hanging)
import Features.Layout.Lowering (Lowerable, PrepareConjunct)
import Features.Layout.ObjectCache (Objects, noObjects)
import Features.Layout.Style (Style)

-- | How the conjuncts are placed: how each is made ready, and the style.
type Placing = { prepare ∷ PrepareConjunct, style ∷ Style }

-- | The conjuncts, those before the last already prepared and hung for a
-- | gap's clearance, the width of every gap, and the last, already hung.
type Group =
  { conjuncts ∷ NonEmptyArray Branch
  , prepared ∷ Array (Maybe Prepared)
  , width ∷ Units
  , last ∷ Fragment
  }

-- | A conjunct still to place: its index, the branch, what was prepared
-- | for it, if anything, and the width of the gap after it.
type Next =
  { index ∷ Int, branch ∷ Branch, prepared ∷ Maybe Prepared, width ∷ Units }

-- | A conjunct ready to place, and the objects it has measured so far.
type Ready = { lowerable ∷ Lowerable, objects ∷ Objects }

-- | Each conjunct before the last hung where the hanging given puts it
-- | and placed, the last first, then all moved so that the first hangs
-- | from the coordination's attachment.
placedRows
  ∷ Placing
  → Hanging
  → Group
  → Either LayoutFailure (NonEmptyArray Placement)
placedRows placing hanging group = do
  placed ← foldM (placedNext placing hanging) (startedWith group.last)
    (Array.reverse earlier)
  pure (rebased placed.rows)
  where
  earlier = Array.mapWithIndex nextOf (NonEmptyArray.init group.conjuncts)
  nextOf index branch =
    { index
    , branch
    , prepared: join (Array.index group.prepared index)
    , width: group.width
    }

-- | The next conjunct to the left hung, a phrase's object no lower than
-- | it must be, and placed before them.
placedNext ∷ Placing → Hanging → Placed → Next → Either LayoutFailure Placed
placedNext placing hanging placed next = do
  ready ← maybe' preparedNow (pure <<< startedFrom) next.prepared
  placedBefore placing.style placed next.width <$> hungNext ready
  where
  -- A function given to `maybe'`, so that a conjunct prepared already is
  -- not made ready again: `maybe`'s first argument, and a `where` value,
  -- are computed on every call.
  preparedNow _ = fresh <$> placing.prepare next.index hanging next.branch
  hungNext ready = case next.branch of
    Phrase _ → clearestBefore placing.style placed next.width
      ready.lowerable
    _ → hungAsItIs ready

-- | A conjunct just made ready, nothing measured.
fresh ∷ Lowerable → Ready
fresh lowerable = { lowerable, objects: noObjects }

-- | A conjunct hung once already, lowered nowhere: hung so again, it is
-- | what that hanging gave, and hung otherwise it starts from the objects
-- | that hanging measured (ruling R24).
startedFrom ∷ Prepared → Ready
startedFrom prepared =
  { lowerable: prepared.ready { hang = hung }
  , objects: prepared.kept.objects
  }
  where
  hung lowering objects = case lowering of
    Nothing → pure prepared.kept
    Just _ → prepared.ready.hang lowering objects

-- | A conjunct hung where it hangs, lowered nowhere, from the objects
-- | measured so far.
hungAsItIs ∷ Ready → Either LayoutFailure Fragment
hungAsItIs ready = _.value <$> ready.lowerable.hang Nothing ready.objects

-- | A phrase hung as high as it stands clear of those placed at the gap's
-- | width used at placement, judged by their extents (owner ruling R1,
-- | `Features.Layout.CoordinationDepth`), and no lower than its object a
-- | band and an em / 16 below the lowest point of them all, where no band
-- | its object occupies is one of theirs; or higher, with a wider gap,
-- | where that saves at least as much height as it adds width (G4e,
-- | `Features.Layout.CoordinationTrade`).
clearestBefore
  ∷ Style → Placed → Units → Lowerable → Either LayoutFailure Fragment
clearestBefore style placed width ready = _.value <$> tradedPhrase
  { gapOf: gapUsed style placed width
  , atLeast: gapAtLeast style placed width
  , blocked: const false
  }
  width
  (belowAll style placed)
  ready
