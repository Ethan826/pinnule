-- | G4e: a joined phrase before the last hung higher, with a wider gap
-- | after it, where that saves more height than it adds width (owner's
-- | ruling 2 of 2026-12-31: one unit of height for one of width; on a
-- | tie the phrase stays, ruled 2027-01-01). In C15 "China" hangs below
-- | "other", so "period" hangs lower still; p. 45 s. 15 of the *Key*
-- | stands its joined phrases 5.73 tall letters apart, level, where its
-- | other groups stand 2.87 to 4.26.
-- |
-- | `Features.Layout.CoordinationDepth` first settles on a hanging as it
-- | always has: the highest whose gap is the least, or the earliest no
-- | wider than the bound's. Its junction's step is the scan's end. A
-- | hanging scores the fall of the junction it actually takes, in layout
-- | units, plus the width of the gap after it (`gapOf`). Each step from
-- | the phrase's own up to the end, the end left out, is then requested
-- | in turn, and a hanging replaces the best only where it scores
-- | strictly less: so the settled hanging stands against an equal, and
-- | among the requests the first of equals. A request whose junction
-- | lands past the end is scored where it lands.
-- |
-- | A junction never rises above the step requested, so the requested
-- | step's fall plus the least gap a phrase drawing the part known there
-- | needs (`atLeast`, `Features.Layout.PhraseBound`) is a bound from
-- | below on its score. A request whose bound is no smaller than the
-- | best score is passed over unhung, as in branch and bound (Land and
-- | Doig, 1960). The phrase hung at its own step, and the settled
-- | hanging, are reused, never hung again: the settled one at the scan's
-- | end and at the request that gave it, where the depth scan asked for a
-- | step above the one its junction took. So are the objects measured.
module Features.Layout.CoordinationTrade
  ( tradedPhrase
  , scoreOf
  ) where

import Prelude

import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..))
import Domain.Fragment (Fragment)
import Domain.Geometry (Units, fromInt, times)
import Domain.Slope (modifierDimensions)
import Features.Layout.CoordinationDepth (settledPhraseFrom)
import Features.Layout.CoordinationSettled (Gaps, Settled, stepOf)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Lowering (Contained, Lowerable, Lowering(..))
import Features.Layout.ObjectCache (Kept, Objects, noObjects)

-- | What the trade holds throughout: the gaps, how the phrase is hung,
-- | the phrase hung at its own step, the hanging the depth scan settled
-- | on, with the step it was requested from, and the scan's end.
type Trading =
  { gaps ∷ Gaps
  , lowerable ∷ Lowerable
  , own ∷ Fragment
  , settled ∷ Settled
  , end ∷ Units
  }

-- | The best hanging so far and its score.
type Best = { fragment ∷ Fragment, score ∷ Units }

-- | The step to request next, the best so far, and the objects measured.
type Scan = { step ∷ Units, best ∷ Best, objects ∷ Objects }

-- | What one request comes to: the scan moved on, or its end.
data Stepped = Next Scan | Done (Either LayoutFailure (Kept Fragment))

-- | The phrase hung as `Features.Layout.CoordinationDepth` settles it,
-- | with the least gap and bound given, or higher where it scores less.
tradedPhrase
  ∷ Gaps
  → Units
  → Units
  → Lowerable
  → Either LayoutFailure (Kept Fragment)
tradedPhrase gaps least bound lowerable = do
  own ← lowerable.hang Nothing noObjects
  settled ← settledPhraseFrom own.objects gaps least bound
    (reusing own lowerable)
  requested
    { gaps
    , lowerable
    , own: own.value
    , settled: settled.value
    , end: stepOf settled.value.fragment
    }
    { step: stepOf own.value
    , best: bestOf gaps settled.value.fragment
    , objects: settled.objects
    }

-- | The fall of the junction the phrase as hung takes, in layout units,
-- | plus the width of the gap after it.
scoreOf ∷ Gaps → Fragment → Units
scoreOf gaps fragment = fallOf (stepOf fragment) <> gaps.gapOf fragment

-- | The best hanging once every step to the end is requested; a loop,
-- | each step a call in tail position.
requested ∷ Trading → Scan → Either LayoutFailure (Kept Fragment)
requested trading scan = case stepped trading scan of
  Next next → requested trading next
  Done result → result

-- | What the scan's step comes to: the end; the phrase hung at its own
-- | step, or the settled hanging at the step it was requested from,
-- | reused; or the request made.
stepped ∷ Trading → Scan → Stepped
stepped trading scan
  | scan.step >= trading.end = ended scan
  | scan.step == stepOf trading.own = reusedWeighed trading trading.own scan
  | Just scan.step == trading.settled.request =
      reusedWeighed trading trading.settled.fragment scan
  | otherwise = requestAt trading scan

-- | The phrase, its hanging at its own step the one given, with the
-- | objects it measured, never hung there again.
reusing ∷ Kept Fragment → Lowerable → Lowerable
reusing own lowerable = lowerable { hang = hung }
  where
  hung lowering objects = case lowering of
    Nothing → Right own
    Just _ → lowerable.hang lowering objects

-- | The scan's end: the best hanging, with the objects measured.
ended ∷ Scan → Stepped
ended scan = Done (Right (keptBest scan))

-- | The scan moved past its step, the hanging given, made there already,
-- | reused.
reusedWeighed ∷ Trading → Fragment → Scan → Stepped
reusedWeighed trading fragment scan =
  Next (weighed trading scan reused)
  where
  reused = { value: fragment, objects: scan.objects }

-- | The request at the scan's step, the part known there taken first.
requestAt ∷ Trading → Scan → Stepped
requestAt trading scan = either failed (screened trading scan)
  (trading.lowerable.within (prunes trading scan) scan.step scan.objects)

-- | The request passed over unhung where its bound rules it out,
-- | otherwise the phrase hung from the step.
screened ∷ Trading → Scan → Kept (Maybe Contained) → Stepped
screened trading scan known = case known.value of
  Just part | prunes trading scan part → Next (passed scan known.objects)
  _ → hungAt trading scan known.objects

-- | The phrase hung from the scan's step, weighed against the best.
hungAt ∷ Trading → Scan → Objects → Stepped
hungAt trading scan objects = either failed (Next <<< weighed trading scan)
  (trading.lowerable.hang (Just (FromStep scan.step)) objects)

-- | Whether a phrase drawing the part given at the scan's step can score
-- | no less than the best: its step's fall plus the least gap it needs.
prunes ∷ Trading → Scan → Contained → Boolean
prunes trading scan part =
  fallOf scan.step <> trading.gaps.atLeast part >= scan.best.score

-- | The scan moved past its step, the hanging kept as the best if it
-- | scores strictly less.
weighed ∷ Trading → Scan → Kept Fragment → Scan
weighed trading scan kept =
  { step: nextStep scan.step, best: better, objects: kept.objects }
  where
  found = bestOf trading.gaps kept.value
  better = if found.score < scan.best.score then found else scan.best

-- | The scan moved past a request passed over unhung.
passed ∷ Scan → Objects → Scan
passed scan objects = scan { step = nextStep scan.step, objects = objects }

failed ∷ LayoutFailure → Stepped
failed failure = Done (Left failure)

bestOf ∷ Gaps → Fragment → Best
bestOf gaps fragment = { fragment, score: scoreOf gaps fragment }

keptBest ∷ Scan → Kept Fragment
keptBest scan = { value: scan.best.fragment, objects: scan.objects }

-- | How far down a junction the steps given lies, in layout units.
fallOf ∷ Units → Units
fallOf steps = times modifierDimensions.fall steps

nextStep ∷ Units → Units
nextStep step = step <> fromInt 1
