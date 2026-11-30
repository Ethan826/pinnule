module Fixture.Number where

secondsPerHour ∷ Number
secondsPerHour = 3600.0

settings ∷ { width ∷ Int, margin ∷ Int }
settings = { width: 80, margin: 4 }

derived ∷ Int
derived = total
  where
  total = 7 -- expect: number

hoursFor ∷ Number → Number
hoursFor seconds = seconds / 3600.0 -- expect: number

half ∷ Number → Number
half amount = amount / 2.0

offset ∷ Int → Int
offset index = index - 1

shifted ∷ Number → Number
shifted amount = amount + -0.5 -- expect: number

isAnswer ∷ Int → Boolean
isAnswer 42 = true -- expect: number
isAnswer _ = false

pointFree ∷ Int → Int
pointFree = add 5 -- expect: number
