module Fixture.Abbreviation where

type Bounds = { lo ∷ Int, upper ∷ Int } -- expect: abbreviation

data Expr = Leaf -- expect: abbreviation

sumAll ∷ Array Int → Int
sumAll values = foldl step zero values
  where
  step acc value = acc + value -- expect: abbreviation

lowerOf ∷ Bounds → Int
lowerOf { lo } = lo -- expect: abbreviation

renamed ∷ Bounds → Int
renamed { lo: lower } = lower

widthOf ∷ Settings → Int
widthOf env = env.width -- expect: abbreviation

exprCount ∷ Array Int → Int -- expect: abbreviation
exprCount values = length values

accepted ∷ Int → Int
accepted value = value

combine ∷ Int → Int → Int
combine a b = a + b
