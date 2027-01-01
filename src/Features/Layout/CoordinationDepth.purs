-- | How deep a phrase among coordinated modifiers hangs its object (owner
-- | ruling R1, P2-T04b review rounds 1 to 3): as high as its own line's
-- | actual crossings allow, at the gap's width used at placement. Joined
-- | phrases trade the depth settled here for a wider gap where that saves
-- | at least as much height as it adds width (G4e, `CoordinationTrade`),
-- | told which request gave the hanging settled on, so as to reuse it.
-- |
-- | The caller (`Features.Layout.Coordination`) gives the gap's width as
-- | Kennedy's fit settles it for the phrase as hung, never less than its
-- | least, and a bound: the depth its object hangs below at the latest.
-- | The phrase hangs at its own step if its gap is the least there.
-- | Otherwise each step from the one after its own to the bound's is
-- | tried, upward to downward, and the first whose gap is the least is
-- | taken (review round 2, F1). No step is skipped: whether one clears is
-- | not monotonic, since the object may clear what lies to its right at
-- | one depth, cross it lower down and clear it again lower still.
-- |
-- | If none gives the least, the phrase hung at the bound settles the gap
-- | at a wider width, and the phrase is hung at the first step whose gap
-- | is no wider (review round 2, F2), found in the same scan. Every step
-- | before it gives a gap wider than the bound's, so a second choice at
-- | the width it settles on picks the same step: the fixed point between
-- | the gap's width and the depth is reached in that one round.
-- |
-- | Bounds (owner ruling R2): the scan hangs the phrase at its own step,
-- | at the bound, and at most once at each step between, each a call in
-- | tail position, so it ends, reusing the objects measured before
-- | (`Features.Layout.ObjectCache`). Where a part of what the phrase
-- | surely draws at a step is known unhung (`PhraseBound`), the gap that
-- | part needs is no wider than the phrase's own, so a step at which it
-- | is wider than the scan looks for is passed unhung, as in branch and
-- | bound, and the scan chooses the same step.
-- |
-- | A line raising a phrase it hung low under the next (G4d,
-- | `Features.Layout.UnderRaise`) runs the same scan with a least gap of
-- | nothing, and passes its blocked steps unhung, by rule
-- | (`Features.Layout.UnderBlocked`), whether or not the phrase hung
-- | there would fit. A phrase hung whose junction lies at a blocked step
-- | is passed over too: never taken as clear, nor kept as the earliest
-- | no wider than the bound's (ruling R23). Where no step serves, the
-- | phrase hung at the bound is taken, blocked or not (ruling R26).
module Features.Layout.CoordinationDepth
  ( clearestPhrase
  , clearestPhraseFrom
  , settledPhraseFrom
  ) where

import Prelude

import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Fragment (Fragment)
import Domain.Geometry (Units, fromInt)
import Features.Layout.CoordinationSettled (Gaps, Settled, stepOf)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Lowering (Contained, Lowerable, Lowering(..))
import Features.Layout.ObjectCache (Kept, Objects, noObjects)

-- | A scan given the gaps, the least gap, the bound and the phrase.
type Scanner a =
  Gaps → Units → Units → Lowerable → Either LayoutFailure (Kept a)

-- | What the scan holds throughout: the gap's widths, its least width,
-- | the width the phrase hung at the bound settles on, the phrase hung
-- | there, the step after the last to try, and how the phrase is hung.
type Scanning =
  { gaps ∷ Gaps
  , least ∷ Units
  , settled ∷ Units
  , deepest ∷ Fragment
  , last ∷ Units
  , lowerable ∷ Lowerable
  }

-- | The step to try next, the first phrase tried whose gap is no wider
-- | than the one the bound settles on, if one has been, and the objects
-- | measured so far.
type Scan = { step ∷ Units, earliest ∷ Maybe Settled, objects ∷ Objects }

-- | What one step of the scan comes to: passed unhung, its gap too wide
-- | whatever is hung there; passed hung, its gap wider than the least;
-- | or the end of the scan.
data Stepped
  = Ruled Objects
  | Passed (Kept Fragment)
  | Ended (Either LayoutFailure (Kept Settled))

-- | The phrase hung at its own step if its gap is the least there,
-- | otherwise at the first step after it at which it is, and if there is
-- | none, at the first at which its gap is no wider than at the bound,
-- | a blocked step never either; failing all, hung at the bound, its
-- | object an em / 16 below the depth given, blocked or not. With every
-- | object the scan measured.
clearestPhrase ∷ Scanner Fragment
clearestPhrase = clearestPhraseFrom noObjects

-- | `clearestPhrase`, the objects measured before it reused (G4d).
clearestPhraseFrom ∷ Objects → Scanner Fragment
clearestPhraseFrom objects gaps least bound lowerable =
  keptFragment <$> settledPhraseFrom objects gaps least bound lowerable
  where
  keptFragment kept = kept { value = kept.value.fragment }

-- | `clearestPhraseFrom`, with the step the phrase was hung from (G4e).
settledPhraseFrom ∷ Objects → Scanner Settled
settledPhraseFrom objects gaps least bound lowerable =
  lowerable.hang Nothing objects >>= fromOwn
  where
  fromOwn own
    | clearAtOwn own.value = Right (unrequestedKept own)
    | otherwise = lowered own
  clearAtOwn own = not (blockedAt gaps own) && gaps.gapOf own <= least
  lowered own = deepestAfter own >>= scannedFrom own.value
  deepestAfter own = lowerable.hang (Just (Beneath bound)) own.objects
  scannedFrom own deepest =
    scanned (scanningOf deepest.value) (scanFrom own deepest)
  scanFrom own deepest =
    { step: nextStep (stepOf own)
    , earliest: unrequested <$> noWider deepest.value own
    , objects: deepest.objects
    }
  scanningOf deepest =
    { gaps
    , least
    , settled: gaps.gapOf deepest
    , deepest
    , last: stepOf deepest
    , lowerable
    }
  noWider deepest fragment
    | blockedAt gaps fragment = Nothing
    | gaps.gapOf fragment <= gaps.gapOf deepest = Just fragment
    | otherwise = Nothing

-- | The phrase at the first step from the one given to the last at which
-- | its gap is the least, otherwise the earliest no wider than the
-- | bound's, otherwise the phrase at the bound; a loop, each step a call
-- | in tail position.
scanned ∷ Scanning → Scan → Either LayoutFailure (Kept Settled)
scanned scanning scan = case stepped scanning scan of
  Ruled objects → scanned scanning (ruledOut scan objects)
  Passed kept → scanned scanning (passed scanning kept scan)
  Ended hung → hung

-- | What the scan's step comes to: the end, past the last step to try;
-- | passed unhung, where what the phrase surely draws there makes the gap
-- | wider than the scan still looks for; otherwise the phrase hung there.
stepped ∷ Scanning → Scan → Stepped
stepped scanning scan
  | scan.step >= scanning.last = Ended (settledOn scanning scan)
  | scanning.gaps.blocked scan.step = Ruled scan.objects
  | otherwise = steppedAt scanning scan

-- | What a step to try comes to, the part known of the phrase there
-- | taken first.
steppedAt ∷ Scanning → Scan → Stepped
steppedAt scanning scan = either failed (screened scanning scan)
  (scanning.lowerable.within rulesOut scan.step scan.objects)
  where
  failed failure = Ended (Left failure)
  rulesOut part = scanning.gaps.atLeast part > soughtWidth scanning scan

-- | The step passed unhung if the part known rules it out, otherwise the
-- | phrase hung there: a step whose gap is wider than the least, and,
-- | until a step no wider than the bound's is found, wider than that,
-- | can change nothing the scan chooses (owner ruling R2 of the
-- | continuation; a bound that prunes a search, as in branch and bound,
-- | Land and Doig, 1960).
screened ∷ Scanning → Scan → Kept (Maybe Contained) → Stepped
screened scanning scan known = case known.value of
  Just part | scanning.gaps.atLeast part > soughtWidth scanning scan →
    Ruled known.objects
  _ → steppedHung scanning scan (hungFrom scanning scan known.objects)

-- | The widest gap a step may have and still change what the scan
-- | chooses: the least, once a step no wider than the bound's is found,
-- | and the bound's until then.
soughtWidth ∷ Scanning → Scan → Units
soughtWidth scanning scan =
  maybe scanning.settled (const scanning.least) scan.earliest

-- | The phrase hung at the step: passed over unkept if its junction,
-- | which may lie past the step asked for, is blocked (G4d review 1,
-- | F2); passed if its gap is wider than the least; otherwise the
-- | scan's end.
steppedHung
  ∷ Scanning → Scan → Either LayoutFailure (Kept Fragment) → Stepped
steppedHung scanning scan hung = case hung of
  Right kept | blockedAt scanning.gaps kept.value → Ruled kept.objects
  Right kept | scanning.gaps.gapOf kept.value > scanning.least → Passed kept
  _ → endedAt scan hung

-- | The scan's end at its step: the phrase as hung there, or the failure.
endedAt ∷ Scan → Either LayoutFailure (Kept Fragment) → Stepped
endedAt scan hung = Ended (requestedAt scan <$> hung)

-- | Whether the phrase as hung stands at a blocked step: its junction's,
-- | not the step it was asked for.
blockedAt ∷ Gaps → Fragment → Boolean
blockedAt gaps fragment = gaps.blocked (stepOf fragment)

-- | The phrase hung from the scan's step, with the objects given.
hungFrom
  ∷ Scanning → Scan → Objects → Either LayoutFailure (Kept Fragment)
hungFrom scanning scan objects =
  scanning.lowerable.hang (Just (FromStep scan.step)) objects

-- | The scan past a step ruled out unhung, with the objects measured.
ruledOut ∷ Scan → Objects → Scan
ruledOut scan objects = scan { step = nextStep scan.step, objects = objects }

-- | Where the scan, ended, hangs the phrase: at the earliest step whose
-- | gap is no wider than the bound's, or at the bound.
settledOn ∷ Scanning → Scan → Either LayoutFailure (Kept Settled)
settledOn scanning scan = Right
  { value: fromMaybe (unrequested scanning.deepest) scan.earliest
  , objects: scan.objects
  }

-- | The scan moved past a step whose phrase is not at its least gap,
-- | keeping it if it is the first no wider than the bound's, and the
-- | objects it measured.
passed ∷ Scanning → Kept Fragment → Scan → Scan
passed scanning kept scan =
  { step: nextStep scan.step
  , earliest: maybe noWider Just scan.earliest
  , objects: kept.objects
  }
  where
  noWider
    | scanning.gaps.gapOf kept.value <= scanning.settled = Just requested.value
    | otherwise = Nothing
  requested = requestedAt scan kept

-- | The phrase hung from the scan's step, that step recorded.
requestedAt ∷ Scan → Kept Fragment → Kept Settled
requestedAt scan kept =
  kept { value = { fragment: kept.value, request: Just scan.step } }

-- | A phrase hung at its own step or at the bound, no step requested.
unrequested ∷ Fragment → Settled
unrequested fragment = { fragment, request: Nothing }

unrequestedKept ∷ Kept Fragment → Kept Settled
unrequestedKept own = own { value = unrequested own.value }

-- | The step after the one the phrase's junction takes.
nextStep ∷ Units → Units
nextStep step = step <> fromInt 1
