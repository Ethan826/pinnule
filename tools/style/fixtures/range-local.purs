module Fixture.RangeLocal where

startOf ∷ { range ∷ { start ∷ Int } } → Int
startOf found = found.range.start

widthOf ∷ Span → Int
widthOf range = range.width
