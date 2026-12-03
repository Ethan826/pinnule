-- | Shared fixtures (P2-T04e ruling 5): `once` builds on the first run
-- | only.
module Test.SharedSpec (sharedSpec) where

import Prelude

import Effect.Class (liftEffect)
import Effect.Ref as Ref
import Test.Shared (once)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

sharedSpec ∷ Spec Unit
sharedSpec = describe "Test.Shared, fixtures built once" do
  it "builds on the first run and gives the same result after" do
    builds ← liftEffect (Ref.new 0)
    let shared = once (Ref.modify (_ + 1) builds)
    firsts ← liftEffect shared
    seconds ← liftEffect shared
    thirds ← liftEffect shared
    [ firsts, seconds, thirds ] `shouldEqual` [ 1, 1, 1 ]
    liftEffect (Ref.read builds) >>= (_ `shouldEqual` 1)
