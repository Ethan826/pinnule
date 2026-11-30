-- style: test-module
module Test.Fixture where

spec = if ready then do
  equal (add 40 2) 42
  else pure unit

later ∷ Int
later = 5

total ∷ Int → Int
total count =
  let doubled = count + count in doubled -- expect: let-in

step acc value = acc + value -- expect: abbreviation
