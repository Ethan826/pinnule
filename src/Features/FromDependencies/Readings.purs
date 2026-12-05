-- | Which dependents each reading of the sentence shares (P2-T06b ruling
-- | 2). Trusted enhanced edges settle every candidate
-- | (`Features.FromDependencies.Enhanced`): one reading, and a candidate
-- | shared by some conjuncts only is refused. Without them each candidate
-- | is read both ways, so with more than two in the sentence the third, in
-- | sentence order, is refused (at most four readings). Otherwise the
-- | readings are the binary numbers over the candidates in sentence
-- | order, the first the most significant bit, 0 the conjunct's own and 1
-- | shared. The cap and the order are the owner's (2026-12-05).
-- |
-- | The branch, settled, over the cap or every reading, is chosen before
-- | any set of shared dependents is built (`maybe'`), so the cap bounds
-- | the work as well as the readings (review 3 F1). Over the cap no
-- | reading is read at all: what one assignment of the candidates
-- | refuses is that reading's fault, and cannot hide `too-many-readings`
-- | (session ruling R2, review 3 F4).
module Features.FromDependencies.Readings
  ( Plan
  , planOf
  ) where

import Prelude

import Data.Array as Array
import Data.Map (Map)
import Data.Maybe (Maybe(..), maybe')
import Data.Set (Set)
import Data.Set as Set
import Domain.Dependencies (Dependencies, WordId)
import Features.FromDependencies.Candidate (Candidate)
import Features.FromDependencies.Enhanced
  ( Enhanced
  , Sharing(..)
  , isTrusted
  , sharingOf
  )
import Features.FromDependencies.Refusal
  ( Culprit(..)
  , Refusal
  , RefusalKind(..)
  )

-- | What settling the candidates refuses, and the dependents each reading
-- | shares, in the readings' order.
type Plan = { refusals ∷ Array Refusal, sharings ∷ Array (Set WordId) }

-- | The most candidates read both ways: four readings.
mostAmbiguous ∷ Int
mostAmbiguous = 2

-- | The readings of the sentence whose candidates, in sentence order, are
-- | given.
planOf ∷ Dependencies → Enhanced → Array Candidate → Plan
planOf sentence enhanced candidates =
  maybe' ambiguous (settledPlan candidates) trusted
  where
  ambiguous _ = ambiguousPlan candidates
  trusted = enhanced.heads >>= trustedIn
  trustedIn heads
    | isTrusted sentence heads = Just heads
    | otherwise = Nothing

-- | One reading, each candidate as its edges have it.
settledPlan ∷ Array Candidate → Map WordId (Array Int) → Plan
settledPlan candidates heads =
  { refusals: map partial (Array.filter (is Partial) candidates)
  , sharings: [ idsOf (Array.filter (is Shared) candidates) ]
  }
  where
  is sharing candidate = sharingOf heads candidate == sharing

-- | Every reading of the candidates, or the third refused.
ambiguousPlan ∷ Array Candidate → Plan
ambiguousPlan candidates =
  maybe' every tooManyPlan (Array.index candidates mostAmbiguous)
  where
  every _ = everyReading candidates

-- | The third candidate refused, and no reading read.
tooManyPlan ∷ Candidate → Plan
tooManyPlan third = { refusals: [ tooMany third ], sharings: [] }

everyReading ∷ Array Candidate → Plan
everyReading candidates = { refusals: [], sharings: readingsOf candidates }

-- | The sets shared, each candidate's choice a bit, the first the most
-- | significant.
readingsOf ∷ Array Candidate → Array (Set WordId)
readingsOf candidates = case Array.uncons candidates of
  Nothing → [ Set.empty ]
  Just { head, tail } → bothWays head (readingsOf tail)

-- | The readings of the later candidates with this one its conjunct's
-- | own, then shared.
bothWays ∷ Candidate → Array (Set WordId) → Array (Set WordId)
bothWays candidate own = own <> map (Set.insert candidate.node.id) own

idsOf ∷ Array Candidate → Set WordId
idsOf candidates = Set.fromFoldable (map _.node.id candidates)

partial ∷ Candidate → Refusal
partial candidate =
  { kind: PartialSharing
  , culprit: WordAt candidate.node.id
  , says: show candidate.node.label <> " has enhanced edges to some "
      <> "conjuncts but not all: shared by some conjuncts only"
  }

tooMany ∷ Candidate → Refusal
tooMany candidate =
  { kind: TooManyReadings
  , culprit: WordAt candidate.node.id
  , says: show candidate.node.label <> " may be shared or its conjunct's "
      <> "own, as two words before it may: more than four readings"
  }
