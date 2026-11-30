module Fixture.Order (exported, late, Shape, Size) where

data Shape = Circle | Square

instance showShape ∷ Show Shape where
  show _ = "shape"

limit ∷ Int
limit = 10

exported ∷ Int → Int
exported value = helper value

helper ∷ Int → Int
helper value = value

late ∷ Int → Int -- expect: module-order
late value = value

data Size = Small | Large -- expect: module-order

threshold ∷ Int -- expect: module-order
threshold = 5
