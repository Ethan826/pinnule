-- | The depth a coordination chooses for each phrase among its conjuncts,
-- | checked by brute force (owner rulings R1 and R2, P2-T04b review
-- | rounds 2 and 3), apart from the scan layout runs
-- | (`Features.Layout.CoordinationDepth`), with what
-- | `Test.CoordinatedContext` gives: the coordination as layout hangs it,
-- | its objects reused by band shift, must be the one hung with every
-- | conjunct hung afresh at every step, nothing reused, the slow exact
-- | scan.
-- |
-- | For each phrase but the last, the phrase is hung afresh from every
-- | step of its junction from its own to the one before the step chosen,
-- | or from the `nearest` steps before it only, where a bound is given,
-- | the other conjuncts forced to the steps chosen for them, and the gap
-- | after it measured: each must be wider than the gap the layout draws
-- | there, or the step would clear at the width used. Forcing every
-- | conjunct to its chosen step must give the drawing the layout gives,
-- | which also shows that the point the test hangs conjuncts from is the
-- | layout's.
module Test.CoordinatedScan
  ( laidOf
  , laidAt
  , scanFaults
  , scanFaultsAt
  , slowFaults
  , scanSpans
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.Traversable (traverse)
import Domain.Diagram (Branch(..), CoordinationBranch)
import Domain.Fragment (Fragment)
import Domain.Geometry (fromInt)
import Features.Layout.Hanging (Hanging)
import Features.Layout.Lowering (Lowering(..), afresh)
import Features.Layout.Style (Style)
import Test.CoordinatedContext
  ( Context
  , Laid
  , chosenAt
  , contextOf
  , drawnWith
  , forcedHang
  , gapsOf
  , hangingOf
  , hungAt
  , replacing
  , wholeSteps
  )

-- | The steps and gaps of the coordination as layout draws it from the
-- | origin.
laidOf ∷ Style → CoordinationBranch → Either String Laid
laidOf style coordination = laidAt style (hangingOf coordination) coordination

-- | The steps and gaps of the coordination as layout draws it, hung as
-- | given.
laidAt ∷ Style → Hanging → CoordinationBranch → Either String Laid
laidAt style hanging coordination =
  _.laid <$> contextOf style hanging coordination

-- | Every way the coordination's choice of depths, hung from the origin,
-- | fails the brute force, every step tried, and the slow exact scan.
scanFaults ∷ Style → CoordinationBranch → Either String (Array String)
scanFaults style coordination = do
  slow ← slowFaults style hanging coordination
  higher ← scanFaultsAt style Nothing hanging coordination
  pure (slow <> higher)
  where
  hanging = hangingOf coordination

-- | A fault if the coordination, hung as given, is not drawn as the slow
-- | exact scan draws it, every conjunct hung afresh at every step it
-- | tries, nothing reused (owner ruling R2).
slowFaults
  ∷ Style → Hanging → CoordinationBranch → Either String (Array String)
slowFaults style hanging coordination = do
  context ← contextOf style hanging coordination
  slow ← drawnWith context (afresh context.real)
  pure (sameAs context slow "hung afresh at every step, the drawing changes")

-- | Every way the coordination's choice of depths, hung as given, fails
-- | the brute force, trying for each phrase every step from its own, or
-- | only the `nearest` steps before the chosen one if a bound is given.
scanFaultsAt
  ∷ Style
  → Maybe Int
  → Hanging
  → CoordinationBranch
  → Either String (Array String)
scanFaultsAt style nearest hanging coordination = do
  context ← contextOf style hanging coordination
  forced ← drawnWith context (afresh (forcedHang context))
  higher ← traverse (higherFaults context nearest)
    (phrasesBeforeLast context)
  pure
    ( sameAs context forced "forced to the chosen steps, the drawing changes"
        <> Array.concat higher
    )

-- | For each phrase but the last, how many steps below its own the
-- | layout hangs it from the origin: how far its scan ran.
scanSpans ∷ Style → CoordinationBranch → Either String (Array Int)
scanSpans style coordination = do
  context ← contextOf style (hangingOf coordination) coordination
  traverse (spanOf context) (phrasesBeforeLast context)
  where
  spanOf context index = do
    own ← hungAt context index Nothing
    let first = fromMaybe 0 (Array.head own.junctions >>= wholeSteps)
    pure (fromMaybe 0 (chosenAt context index >>= wholeSteps) - first)

-- | The index of each phrase among the conjuncts but the last.
phrasesBeforeLast ∷ Context → Array Int
phrasesBeforeLast context = Array.catMaybes
  (Array.mapWithIndex phraseIndex (Array.dropEnd 1 context.conjuncts))
  where
  phraseIndex index branch = case branch of
    Phrase _ → Just index
    _ → Nothing

-- | Every step from the phrase's own, or from the `nearest` before its
-- | chosen step if a bound is given, to the one before its chosen step
-- | at which, hung there, its junction stands above the chosen one and
-- | its gap is no wider than the one drawn.
higherFaults ∷ Context → Maybe Int → Int → Either String (Array String)
higherFaults context nearest index = do
  own ← hungAt context index Nothing
  let
    first = fromMaybe 0 (Array.head own.junctions >>= wholeSteps)
    last = fromMaybe 0 (chosenAt context index >>= wholeSteps)
    from = maybe first (max first <<< (last - _)) nearest
  faultsFrom context index { step: from, last, found: [] }

-- | The steps still to try, the step after the last, and the faults
-- | found so far.
type Steps = { step ∷ Int, last ∷ Int, found ∷ Array String }

-- | The faults at every step from the one given to the one before the
-- | last; a loop, each step a call in tail position, ending at the last.
faultsFrom ∷ Context → Int → Steps → Either String (Array String)
faultsFrom context index steps = case triedAt context index steps of
  Just (Right fault) → faultsFrom context index (onward steps fault)
  Just (Left reason) → Left reason
  Nothing → Right steps.found

-- | The fault at the step, if it is one to try.
triedAt ∷ Context → Int → Steps → Maybe (Either String (Maybe String))
triedAt context index steps
  | steps.step >= steps.last = Nothing
  | otherwise = Just (faultAt context index steps.last steps.step)

-- | The steps moved on by one, the fault found kept.
onward ∷ Steps → Maybe String → Steps
onward steps fault = steps
  { step = steps.step + 1, found = steps.found <> Array.fromFoldable fault }

-- | The fault at the step, if the phrase hung from it stands above its
-- | chosen step and its gap is no wider than the one drawn.
faultAt ∷ Context → Int → Int → Int → Either String (Maybe String)
faultAt context index last step = do
  fragment ← hungAt context index (Just (FromStep (fromInt step)))
  drawn ← drawnWith context (afresh (replacing context index fragment))
  let
    taken = Array.head fragment.junctions >>= wholeSteps
    above = fromMaybe false (map (_ < last) taken)
    gap = Array.index (gapsOf drawn) index
    narrow = gap <= Array.index context.laid.gaps index
  pure (if above && narrow then Just named else Nothing)
  where
  named = "conjunct " <> show index <> " clears from step " <> show step

-- | The fault given if the drawing given is not the one laid.
sameAs ∷ Context → Fragment → String → Array String
sameAs context other fault
  | sameDrawing context.drawn other = []
  | otherwise = [ fault ]

-- | Whether two fragments draw the same: their primitives, their extents
-- | and their junctions' steps.
sameDrawing ∷ Fragment → Fragment → Boolean
sameDrawing drawn other = other.primitives == drawn.primitives
  && other.extent == drawn.extent
  && other.junctions == drawn.junctions
