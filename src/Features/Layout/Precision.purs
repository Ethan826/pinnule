-- | How precisely a phrase is drawn, and how the junction steps a rough
-- | measuring found are handed down (P2-T03, review round 4, F2): a
-- | slot's phrases measured once roughly and once exactly in place, each
-- | at the step the rough measuring found, given in tree order. A fork
-- | hands them on the same way (P2-T04, review round 1, F1): its
-- | conjuncts' parts in order, each conjunct's from its first stretch to
-- | its last, then its shared modifiers, as its fragment records them
-- | (`Features.Layout.Fork`); a coordination of modifiers records its
-- | conjuncts' in order (P2-T04b, `Features.Layout.Coordination`), and
-- | hands them on only where it hangs its phrases below all to their
-- | right: where it scans, each phrase among them searches at every step
-- | tried (`Features.Layout.Branch`, review round 3, F2).
module Features.Layout.Precision
  ( Precision(..)
  , ForkPrecisions
  , branchPrecisions
  , coordinationConjuncts
  , forkPrecisions
  , precisionAt
  , withoutSteps
  , appositivePrecision
  , objectPrecision
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (foldl, sum)
import Data.Maybe (fromMaybe, maybe)
import Domain.Diagram
  ( Branch(..)
  , Conjunct
  , CoordinationBranch
  , Fork
  , Part(..)
  , Slot
  )
import Domain.Diagram.Appositive (compoundOf, slotBranches)
import Domain.Geometry (Units)

-- | How a phrase is measured: its object once and moved to each step
-- | tried, or in place at the step found, given in tree order for it and
-- | the phrases nested in it where a rough measuring has found them, or
-- | otherwise found first by such a measuring.
data Precision = Rough | Exact (Array Units)

-- | The precision of each part of each conjunct's line, and of each
-- | shared modifier.
type ForkPrecisions =
  { lines ∷ Array (Array Precision), shared ∷ Array Precision }

-- | The precision for each branch of a slot: rough for all, or each
-- | branch's share of the steps given, in tree order, a branch taking
-- | one for each phrase it draws.
branchPrecisions ∷ Precision → Array Branch → Array Precision
branchPrecisions precision branches =
  sharedOut precision (map phraseCount branches)

-- | The precision of each part of each conjunct's line and of each
-- | shared modifier of a fork: rough for all, or each one's share of the
-- | steps given, in the order the fork records its phrases' steps.
forkPrecisions ∷ Precision → Fork → ForkPrecisions
forkPrecisions precision fork =
  { lines: chunksOf (map Array.length lines) (Array.take partCount shares)
  , shared: Array.drop partCount shares
  }
  where
  lines = map partsOf (conjunctsOf fork)
  partCount = sum (map Array.length lines)
  counts = map recordedIn (Array.concat lines) <> map phraseCount fork.shared
  shares = sharedOut precision counts

-- | The precision of the item at the index given, exact with no steps
-- | where there is none.
precisionAt ∷ Array Precision → Int → Precision
precisionAt precisions index =
  fromMaybe (Exact []) (Array.index precisions index)

-- | The precision with no steps found: rough, or exact from a search of
-- | its own; what a slant's dependents and a phrase's adverbs, which take
-- | no share of the steps, are measured at.
withoutSteps ∷ Precision → Precision
withoutSteps precision = case precision of
  Rough → Rough
  Exact _ → Exact []

-- | The precision for a slot's compound appositive given the slot's:
-- | rough, or exact at the steps after those of the slot's own branches,
-- | which come first in tree order.
appositivePrecision ∷ Precision → Slot → Precision
appositivePrecision precision slot = case precision of
  Rough → Rough
  Exact steps → Exact (afterBranches slot steps)

-- | The precision for a phrase's object given the phrase's: rough, or
-- | exact at the steps for the phrases nested in it, which follow the
-- | phrase's own.
objectPrecision ∷ Precision → Precision
objectPrecision precision = case precision of
  Rough → Rough
  Exact steps → Exact (Array.drop 1 steps)

-- | Each of a coordination's conjuncts in source order, the order its
-- | phrases' steps are recorded in.
coordinationConjuncts ∷ CoordinationBranch → Array Branch
coordinationConjuncts coordination = Array.cons coordination.first
  (map _.branch (NonEmptyArray.toArray coordination.rest))

-- | Rough for each item, or each item's share of the steps, its size the
-- | count given for it.
sharedOut ∷ Precision → Array Int → Array Precision
sharedOut precision counts = case precision of
  Rough → map (const Rough) counts
  Exact steps → map Exact (chunksOf counts steps)

-- | How many phrases a branch draws, itself included, in the order their
-- | junctions are recorded: a phrase, then those in its object.
phraseCount ∷ Branch → Int
phraseCount branch = case branch of
  Slant slant → countIn slant.dependents
  Phrase phrase → withPhraseItself (recordedIn phrase.object)
  Coordination coordination → countIn (coordinationConjuncts coordination)

-- | How many junction steps a part records: a slot's branches', then its
-- | compound appositive's as a fork's (P2-T05b), or a fork's, its
-- | conjuncts' parts in order and then its shared modifiers.
recordedIn ∷ Part → Int
recordedIn part = case part of
  Plain slot → slotCount slot
  Forked fork → forkCount fork

-- | A slot's branches' steps, then its compound appositive's, if any.
slotCount ∷ Slot → Int
slotCount slot = countIn (slotBranches slot)
  + maybe 0 forkCount (compoundOf slot)

-- | The steps after those of the slot's own branches.
afterBranches ∷ Slot → Array Units → Array Units
afterBranches slot steps = Array.drop (countIn slot.branches) steps

forkCount ∷ Fork → Int
forkCount fork =
  sum (map recordedIn (Array.concatMap partsOf (conjunctsOf fork)))
    + countIn fork.shared

-- | How many phrases the branches draw.
countIn ∷ Array Branch → Int
countIn branches = sum (map phraseCount branches)

withPhraseItself ∷ Int → Int
withPhraseItself count = count + 1

-- | Each conjunct in source order.
conjunctsOf ∷ Fork → Array Conjunct
conjunctsOf fork = Array.cons fork.first
  (map _.conjunct (NonEmptyArray.toArray fork.rest))

-- | A conjunct's parts along its line: its first stretch, then each
-- | later one.
partsOf ∷ Conjunct → Array Part
partsOf conjunct = Array.cons (Plain conjunct.first) (map _.slot conjunct.rest)

-- | The items cut into consecutive chunks of the sizes given.
chunksOf ∷ ∀ a. Array Int → Array a → Array (Array a)
chunksOf sizes items =
  (foldl cut { rest: items, chunks: [] } sizes).chunks
  where
  cut so size =
    { rest: Array.drop size so.rest
    , chunks: Array.snoc so.chunks (Array.take size so.rest)
    }
