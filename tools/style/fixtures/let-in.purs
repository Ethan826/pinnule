module Fixture.LetIn where

inDo ∷ Effect Int
inDo = do
  let doubled = one + one
  pure doubled

total ∷ Int → Int
total count =
  let doubled = count + count in doubled -- expect: let-in

viaWhere ∷ Int → Int
viaWhere count = doubled
  where
  doubled = count + count
