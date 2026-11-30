module Fixture.Range where

import Data.Array (range, (..))

lastIndex ∷ Int
lastIndex = 9

digits ∷ Array Int
digits = range 0 9

hours ∷ Array Int
hours = 0 .. (lastIndex + 1)

passed ∷ Array (Array Int)
passed = map (range 1) digits -- expect: range

positions ∷ Array Int → Array Int
positions items = range 0 (length items - 1) -- expect: range

counted ∷ Int → Array Int
counted total = 1 .. total -- expect: range

builder ∷ Int → Array Int
builder = range 0 -- expect: range

asOperator ∷ Int → Int → Array Int
asOperator = (..) -- expect: range
