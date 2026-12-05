-- | A mapped value, or every refusal met on the way (the validation
-- | applicative: McBride and Paterson, "Applicative programming with
-- | effects", JFP 18(1), 2008, section 5). Two parts mapped side by side
-- | keep both parts' refusals, so the bridge sees every refusal in the
-- | tree and reports the first in its order, whatever order the tree was
-- | read in. It has no `Bind`: a bind would stop at the first refusal.
-- |
-- | Beside the outcome it keeps a list, as a writer does, and the pair is
-- | again an applicative, the product of the two: each word the mapping
-- | stopped at without reading below it, with the part to read it in
-- | (`Features.FromDependencies.Role`), so the rules can be applied below
-- | it later (P2-T06 review F9).
module Features.FromDependencies.Mapped
  ( Mapped
  , refused
  , refusedAll
  , refusedPending
  , checked
  , mappedEither
  , pendingOf
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (maybe)
import Features.FromDependencies.Refusal (Refusal)
import Features.FromDependencies.Role (Pending)

newtype Mapped a = Mapped
  { outcome ∷ Either (NonEmptyArray Refusal) a, pending ∷ Array Pending }

instance Functor Mapped where
  map change (Mapped mapped) =
    Mapped { outcome: map change mapped.outcome, pending: mapped.pending }

instance Apply Mapped where
  apply (Mapped function) (Mapped argument) = Mapped
    { outcome: applied function.outcome argument.outcome
    , pending: function.pending <> argument.pending
    }

instance Applicative Mapped where
  pure value = Mapped { outcome: Right value, pending: [] }

-- | A part that cannot be mapped, refused.
refused ∷ ∀ a. Refusal → Mapped a
refused refusal = refusedAll (NonEmptyArray.singleton refusal)

-- | A part refused for every reason given.
refusedAll ∷ ∀ a. NonEmptyArray Refusal → Mapped a
refusedAll refusals = Mapped { outcome: Left refusals, pending: [] }

-- | A part refused, with the words below it left to read.
refusedPending ∷ ∀ a. Refusal → Array Pending → Mapped a
refusedPending refusal pending =
  Mapped { outcome: Left (NonEmptyArray.singleton refusal), pending }

-- | Unit, or each refusal given.
checked ∷ Array Refusal → Mapped Unit
checked refusals =
  maybe (pure unit) refusedAll (NonEmptyArray.fromArray refusals)

mappedEither ∷ ∀ a. Mapped a → Either (NonEmptyArray Refusal) a
mappedEither (Mapped mapped) = mapped.outcome

-- | The words the mapping stopped at, with the part to read each in.
pendingOf ∷ ∀ a. Mapped a → Array Pending
pendingOf (Mapped mapped) = mapped.pending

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
