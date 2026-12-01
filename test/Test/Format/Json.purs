-- | The decoding applicative (T04 ruling 1): it keeps every failure, in
-- | order, where a monad would stop at the first. It is the validation
-- | applicative (McBride and Paterson, "Applicative programming with
-- | effects", JFP 18(1), 2008, section 4), and its laws hold exactly.
module Test.Format.Json (jsonSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Effect.Class (liftEffect)
import Format.Json (DecodeFailure, Decoded, decodedEither, refusal)
import Test.QuickCheck.Arbitrary (arbitrary)
import Test.QuickCheck.Gen (Gen, chooseInt, oneOf)
import Test.QuickCheck.Laws (A, B, C)
import Test.QuickCheck.Laws.Control.Applicative (checkApplicativeGen)
import Test.QuickCheck.Laws.Control.Apply (checkApplyGen)
import Test.QuickCheck.Laws.Data.Functor (checkFunctorGen)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

jsonSpec ∷ Spec Unit
jsonSpec = describe "Format.Json, the decoding applicative" do
  it "keeps both failures of two, the first first" do
    decodedEither (pairOf (refusal first) (refusal second))
      `shouldEqual` Left (NonEmptyArray.cons' first [ second ])
  it "keeps one failure beside a success" do
    decodedEither (pairOf (pure 1) (refusal second))
      `shouldEqual` Left (NonEmptyArray.singleton second)
    decodedEither (pairOf (refusal first) (pure 2))
      `shouldEqual` Left (NonEmptyArray.singleton first)
  it "succeeds when both succeed" do
    decodedEither (pairOf (pure 1) (pure 2)) `shouldEqual` Right [ 1, 2 ]
  it "is a lawful Functor, Apply and Applicative" do
    liftEffect (checkFunctorGen (genDecoded arbitrary ∷ Gen (Decoded A)))
    liftEffect (checkApplyGen genA genAB genBC)
    liftEffect (checkApplicativeGen genA genAB genBC)
  where
  first = { path: "a", expected: "a string", found: "1" }
  second = { path: "b[0]", expected: "an array", found: "null" }
  pairOf a b = listed <$> a <*> b
  listed a b = [ a, b ]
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
