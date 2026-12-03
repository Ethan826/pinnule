-- | The decoding applicative (T04 ruling 1): it keeps every failure, in
-- | order, where a monad would stop at the first. It is the validation
-- | applicative (McBride and Paterson, "Applicative programming with
-- | effects", JFP 18(1), 2008, section 4), and its laws hold exactly
-- | (`Test.Format.JsonProperties`).
module Test.Format.Json (jsonSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Format.Json (decodedEither, refusal)
import Test.Deferred (deferred)
import Test.Format.JsonProperties (jsonProperties)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.Tier.FastSampled (smallChecks)

jsonSpec ∷ Spec Unit
jsonSpec = describe "Format.Json, the decoding applicative" do
  it "keeps both failures of two, the first first" $ deferred \_ →
    decodedEither (pairOf (refusal first) (refusal second))
      `shouldEqual` Left (NonEmptyArray.cons' first [ second ])
  it "keeps one failure beside a success" (deferred keepsOneFailure)
  it "succeeds when both succeed" $ deferred \_ →
    decodedEither (pairOf (pure 1) (pure 2)) `shouldEqual` Right [ 1, 2 ]
  smallChecks jsonProperties
  where
  keepsOneFailure _ = do
    decodedEither (pairOf (pure 1) (refusal second))
      `shouldEqual` Left (NonEmptyArray.singleton second)
    decodedEither (pairOf (refusal first) (pure 2))
      `shouldEqual` Left (NonEmptyArray.singleton first)
  first = { path: "a", expected: "a string", found: "1" }
  second = { path: "b[0]", expected: "an array", found: "null" }
  pairOf a b = listed <$> a <*> b
  listed a b = [ a, b ]
