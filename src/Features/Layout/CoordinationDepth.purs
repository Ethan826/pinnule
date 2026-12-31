-- | How deep a phrase among coordinated modifiers hangs its object (owner
-- | ruling R1, P2-T04b review rounds 1 to 3): as high as its own line's
-- | actual crossings allow, at the gap's width actually used at
-- | placement.
-- |
-- | The caller (`Features.Layout.Coordination`) gives the width of the
-- | gap after the phrase that Kennedy's fit settles on for the phrase as
-- | hung, never less than the gap's least width, and a bound: the depth
-- | its object hangs below at the latest. The phrase hangs at its own
-- | step if its gap is the least there. Otherwise every step of its
-- | junction from the one after its own to the bound's is tried in turn,
-- | upward to downward, and the first at which the gap is the least is
-- | taken (review round 2, F1): whether a step clears is not monotonic in
-- | the step, since the phrase's object may clear what lies to its right
-- | at one depth, cross it lower down and clear it again lower still, so
-- | no step is skipped.
-- |
-- | If no step gives the least width, the phrase hanging at the bound
-- | settles the gap at a wider width, and the phrase is hung instead at
-- | the first step at which its gap is no wider than that (review round
-- | 2, F2), found in the same scan. That step's own width is then the gap
-- | used, and no step before it gives a gap that narrow, since every step
-- | before it gives one wider than the bound's: so a second choice made
-- | at the width it settles on picks the same step. The fixed point
-- | between the gap's width and the depth is reached in that one round,
-- | and no second round is run.
-- |
-- | Bounds (owner ruling R2): the scan hangs the phrase at its own step,
-- | at the bound, and at most once at each step between, each a call in
-- | tail position, so it ends. Each hanging reuses the objects measured
-- | before it (`Features.Layout.ObjectCache`): an object is measured in
-- | place at most once for each residue of its step modulo the band
-- | period and each precision. Most steps are not hung at all (R2 of the
-- | continuation): where a part of what the phrase surely draws at a
-- | step is known without hanging it (`Features.Layout.PhraseBound`), the
-- | gap that part alone needs is no wider than the phrase's own, so a
-- | step at which it is already wider than the scan looks for is passed
-- | unhung, as in branch and bound, and the scan chooses the same step.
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
  ( Gaps
  , clearestPhrase
  , clearestPhraseFrom
  , tradedPhrase
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Fragment (Fragment)
import Domain.Geometry (Units, fromInt, times)
import Domain.Slope (modifierDimensions)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Lowering (Contained, Lowerable, Lowering(..))
import Features.Layout.ObjectCache (Kept, Objects, noObjects)

-- | How wide the gap after the phrase is: as hung, and at the least for a
-- | phrase that draws the part given; and the steps passed over by rule,
-- | unhung (G4d's blocked steps; none for a coordination).
type Gaps =
  { gapOf ∷ Fragment → Units
  , atLeast ∷ Contained → Units
  , blocked ∷ Units → Boolean
  }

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
type Scan = { step ∷ Units, earliest ∷ Maybe Fragment, objects ∷ Objects }

-- | What one step of the scan comes to: passed unhung, its gap too wide
-- | whatever is hung there; passed hung, its gap wider than the least;
-- | or the end of the scan.
data Stepped
  = Ruled Objects
  | Passed (Kept Fragment)
  | Ended (Either LayoutFailure (Kept Fragment))

-- | The phrase hung at its own step if its gap is the least there,
-- | otherwise at the first step after it at which it is, and if there is
-- | none, at the first at which its gap is no wider than at the bound,
-- | a blocked step never either; failing all, hung at the bound, its
-- | object an em / 16 below the depth given, blocked or not. With every
-- | object the scan measured.
clearestPhrase
  ∷ Gaps
  → Units
  → Units
  → Lowerable
  → Either LayoutFailure (Kept Fragment)
clearestPhrase = clearestPhraseFrom noObjects

-- | `clearestPhrase`, the objects measured before it reused (G4d).
clearestPhraseFrom
  ∷ Objects
  → Gaps
  → Units
  → Units
  → Lowerable
  → Either LayoutFailure (Kept Fragment)
clearestPhraseFrom objects gaps least bound lowerable =
  lowerable.hang Nothing objects >>= fromOwn
  where
  fromOwn own
    | clearAtOwn own.value = Right own
    | otherwise = lowered own
  clearAtOwn own = not (blockedAt gaps own) && gaps.gapOf own <= least
  lowered own = deepestAfter own >>= scannedFrom own.value
  deepestAfter own = lowerable.hang (Just (Beneath bound)) own.objects
  scannedFrom own deepest =
    scanned (scanningOf deepest.value) (scanFrom own deepest)
  scanFrom own deepest =
    { step: nextStep (stepOf own)
    , earliest: noWider deepest.value own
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

-- | How many units of height one unit of the gap's width must save (G4e).
heightForWidth ∷ Int
heightForWidth = 2

-- | `clearestPhrase`, then raised to a step before the one it takes if
-- | the height saved is worth the width the gap grows by: of all steps,
-- | the one with the least height plus weighted gap, the first of equals.
tradedPhrase
  ∷ Gaps
  → Units
  → Units
  → Lowerable
  → Either LayoutFailure (Kept Fragment)
tradedPhrase gaps least bound lowerable =
  clearestPhrase gaps least bound lowerable >>= fromClearest
  where
  fromClearest kept = do
    own ← lowerable.hang Nothing kept.objects
    traded gaps lowerable (stepOf kept.value) (stepOf own.value)
      { value: kept.value, objects: own.objects }

-- | The best phrase of those from the step to the last, given the best
-- | so far; a loop, each step a call in tail position.
traded
  ∷ Gaps
  → Lowerable
  → Units
  → Units
  → Kept Fragment
  → Either LayoutFailure (Kept Fragment)
traded gaps lowerable last step best
  | step >= last = Right best
  | otherwise =
      case tried of
        Left failure → Left failure
        Right next → traded gaps lowerable last (nextStep step) next
      where
      tried = lowerable.within rulesOut step best.objects >>= hungUnless
      sought = costOf (stepOf best.value) (gaps.gapOf best.value)
      costOf at gap = times modifierDimensions.fall at
        <> times heightForWidth gap
      rulesOut part = costOf step (gaps.atLeast part) >= sought
      hungUnless known = case known.value of
        Just part | rulesOut part → Right best { objects = known.objects }
        _ → better <$> lowerable.hang (Just (FromStep step)) known.objects
      better kept
        | costOf (stepOf kept.value) (gaps.gapOf kept.value) < sought = kept
        | otherwise = best { objects = kept.objects }

-- | The phrase at the first step from the one given to the last at which
-- | its gap is the least, otherwise the earliest no wider than the
-- | bound's, otherwise the phrase at the bound; a loop, each step a call
-- | in tail position.
scanned ∷ Scanning → Scan → Either LayoutFailure (Kept Fragment)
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
  _ → steppedHung scanning (hungFrom scanning scan known.objects)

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
steppedHung ∷ Scanning → Either LayoutFailure (Kept Fragment) → Stepped
steppedHung scanning hung = case hung of
  Right kept | blockedAt scanning.gaps kept.value → Ruled kept.objects
  Right kept | scanning.gaps.gapOf kept.value > scanning.least → Passed kept
  _ → Ended hung

-- | Whether the phrase as hung stands at a blocked step: its junction's,
-- | not the step it was asked for.
blockedAt ∷ Gaps → Fragment → Boolean
blockedAt gaps fragment = gaps.blocked (stepOf fragment)

-- | The phrase hung from the scan's step, with the objects given.
hungFrom
  ∷ Scanning → Scan → Objects → Either LayoutFailure (Kept Fragment)
hungFrom scanning scan objects =
  scanning.lowerable.hang (Just (FromStep scan.step)) objects

-- | The scan moved past a step ruled out unhung, with the objects
-- | measured.
ruledOut ∷ Scan → Objects → Scan
ruledOut scan objects = scan { step = nextStep scan.step, objects = objects }

-- | Where the scan, ended, hangs the phrase: at the earliest step whose
-- | gap is no wider than the bound's, or at the bound.
settledOn ∷ Scanning → Scan → Either LayoutFailure (Kept Fragment)
settledOn scanning scan = Right
  { value: fromMaybe scanning.deepest scan.earliest, objects: scan.objects }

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
    | scanning.gaps.gapOf kept.value <= scanning.settled = Just kept.value
    | otherwise = Nothing

-- | The step a phrase's junction takes, the first its fragment records.
stepOf ∷ Fragment → Units
stepOf fragment = fromMaybe (fromInt 0) (Array.head fragment.junctions)

-- | The step after the one the phrase's junction takes.
nextStep ∷ Units → Units
nextStep step = step <> fromInt 1
