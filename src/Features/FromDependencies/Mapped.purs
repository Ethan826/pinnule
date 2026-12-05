-- | A mapped value, or every refusal met on the way (the validation
-- | applicative: McBride and Paterson, "Applicative programming with
-- | effects", JFP 18(1), 2008, section 5). Two parts mapped side by side
-- | keep both parts' refusals, so the bridge sees every refusal in the
-- | tree and reports the first in its order, whatever order the tree was
-- | read in. It has no `Bind`: a bind would stop at the first refusal.
-- |
-- | Beside the outcome it keeps two lists, as a writer does, and the
-- | whole is again an applicative, the product of the three: each word
-- | the mapping stopped at without reading below it, with the part to
-- | read it in (`Features.FromDependencies.Role`), so the rules can be
-- | applied below it later (P2-T06 review F9); and each dependent it met
-- | that a coordination's conjuncts may share (P2-T06b ruling 2).
-- |
-- | `settledBy` checks a mapped value with a function that may refuse it,
-- | as a smart constructor does. Only a value can be checked, so the
-- | refusals already met are all kept: it is the validation's own
-- | `andThen`, not a bind.
module Features.FromDependencies.Mapped
  ( Mapped
  , refused
  , refusedAll
  , refusedPending
  , leftToRead
  , noted
  , checked
  , settledBy
  , mappedEither
  , pendingOf
  , candidatesOf
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Maybe (maybe)
import Features.FromDependencies.Candidate (Candidate)
import Features.FromDependencies.Refusal (Refusal)
import Features.FromDependencies.Role (Pending)

newtype Mapped a = Mapped
  { outcome ∷ Either (NonEmptyArray Refusal) a
  , pending ∷ Array Pending
  , candidates ∷ Array Candidate
  }

instance Functor Mapped where
  map change (Mapped mapped) = Mapped mapped
    { outcome = map change mapped.outcome }

instance Apply Mapped where
  apply (Mapped function) (Mapped argument) = Mapped
    { outcome: applied function.outcome argument.outcome
    , pending: function.pending <> argument.pending
    , candidates: function.candidates <> argument.candidates
    }

instance Applicative Mapped where
  pure value = Mapped { outcome: Right value, pending: [], candidates: [] }

-- | A part that cannot be mapped, refused.
refused ∷ ∀ a. Refusal → Mapped a
refused refusal = refusedAll (NonEmptyArray.singleton refusal)

-- | A part refused for every reason given.
refusedAll ∷ ∀ a. NonEmptyArray Refusal → Mapped a
refusedAll refusals =
  Mapped { outcome: Left refusals, pending: [], candidates: [] }

-- | A part refused, with the words below it left to read.
refusedPending ∷ ∀ a. Refusal → Array Pending → Mapped a
refusedPending refusal pending = Mapped
  { outcome: Left (NonEmptyArray.singleton refusal)
  , pending
  , candidates: []
  }

-- | Nothing refused, and the words given left to read.
leftToRead ∷ Array Pending → Mapped Unit
leftToRead pending =
  Mapped { outcome: Right unit, pending, candidates: [] }

-- | Nothing refused, and the dependents given noted as candidates.
noted ∷ Array Candidate → Mapped Unit
noted candidates =
  Mapped { outcome: Right unit, pending: [], candidates }

-- | Unit, or each refusal given.
checked ∷ Array Refusal → Mapped Unit
checked refusals =
  maybe (pure unit) refusedAll (NonEmptyArray.fromArray refusals)

-- | The value checked by the function, or its refusal; refusals already
-- | met, the words left to read and the candidates are kept.
settledBy ∷ ∀ a b. (a → Either Refusal b) → Mapped a → Mapped b
settledBy check (Mapped mapped) = Mapped mapped
  { outcome = mapped.outcome >>= either single Right <<< check }
  where
  single refusal = Left (NonEmptyArray.singleton refusal)

mappedEither ∷ ∀ a. Mapped a → Either (NonEmptyArray Refusal) a
mappedEither (Mapped mapped) = mapped.outcome

-- | The words the mapping stopped at, with the part to read each in.
pendingOf ∷ ∀ a. Mapped a → Array Pending
pendingOf (Mapped mapped) = mapped.pending

-- | The dependents met that a coordination's conjuncts may share.
candidatesOf ∷ ∀ a. Mapped a → Array Candidate
candidatesOf (Mapped mapped) = mapped.candidates

-- | The function applied, or the refusals of both sides.
applied
  ∷ ∀ a b
  . Either (NonEmptyArray Refusal) (a → b)
  → Either (NonEmptyArray Refusal) a
  → Either (NonEmptyArray Refusal) b
applied function argument = case function, argument of
  Left first, Left second → Left (append first second)
  Left first, Right _ → Left first
  Right _, Left second → Left second
  Right change, Right value → Right (change value)
