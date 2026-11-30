module Fixture.OrderSynonym where

type Check = Int → Boolean

always ∷ Check
always = const true

limit ∷ Int -- expect: module-order
limit = 10
