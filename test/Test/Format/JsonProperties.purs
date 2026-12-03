-- | The decoding applicative's laws (McBride and Paterson, "Applicative
-- | programming with effects", JFP 18(1), 2008, section 4), at
-- | quickcheck-laws' fixed size in both tiers (P2-T04e ruling 4).
module Test.Format.JsonProperties (jsonProperties) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Effect.Class (liftEffect)
import Format.Json (DecodeFailure, Decoded, refusal)
import Test.QuickCheck.Arbitrary (arbitrary)
import Test.QuickCheck.Gen (Gen, chooseInt, oneOf)
import Test.QuickCheck.Laws (A, B, C)
import Test.QuickCheck.Laws.Control.Applicative (checkApplicativeGen)
import Test.QuickCheck.Laws.Control.Apply (checkApplyGen)
import Test.QuickCheck.Laws.Data.Functor (checkFunctorGen)
import Test.Sampled (SampledGroup, laws)

jsonProperties ∷ SampledGroup
jsonProperties =
  { path: [ "Format.Json, the decoding applicative" ]
  , checks:
      [ laws "is a lawful Functor, Apply and Applicative" do
          liftEffect (checkFunctorGen genA)
          liftEffect (checkApplyGen genA genAB genBC)
          liftEffect (checkApplicativeGen genA genAB genBC)
      ]
  }
  where
  genA = genDecoded arbitrary ∷ Gen (Decoded A)
  genAB = genDecoded arbitrary ∷ Gen (Decoded (A → B))
  genBC = genDecoded arbitrary ∷ Gen (Decoded (B → C))

-- | A success, or one of a few failures, so that two refusals often meet.
genDecoded ∷ ∀ a. Gen a → Gen (Decoded a)
genDecoded genValue = oneOf
  (NonEmptyArray.cons' (pure <$> genValue) [ refusal <$> genFailure ])

genFailure ∷ Gen DecodeFailure
genFailure = failureAt <$> chooseInt 0 3
  where
  failureAt index =
    { path: "p" <> show index, expected: "e", found: show index }
