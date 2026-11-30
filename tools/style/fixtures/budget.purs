module Fixture.Budget where

longList ∷ Array String
longList = -- expect: budget-lines
  [ "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  ]

longEnough ∷ Array String
longEnough =
  [ "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  , "item"
  ]

manyHelpers ∷ Int → Int
manyHelpers start = first start -- expect: budget-where
  where
  first value = second value
  second value = third value
  third value = fourth value
  fourth value = fifth value
  fifth value = sixth value
  sixth value = seventh value
  seventh value = eighth value
  eighth value = ninth value
  ninth value = value

classify ∷ Shade → String
classify shade = case shade of -- expect: budget-branches
  Red → describe red
  Orange → describe orange
  Yellow → describe yellow
  Green → describe green
  Blue → describe blue
  Indigo → describe indigo
  Violet → describe violet
  Black → describe black
  White → describe white

lookupTable ∷ Shade → String
lookupTable shade = case shade of
  Red → red
  Orange → orange
  Yellow → yellow
  Green → green
  Blue → blue
  Indigo → indigo
  Violet → violet
  Black → black
  White → white

deep ∷ Shade → Shade → String
deep first second = case first of -- expect: budget-depth
  Red → outer
    where
    outer = case second of
      Red → inner
        where
        inner = describe second
      _ → plain
  _ → plain

shallow ∷ Shade → Shade → String
shallow first second = case first of
  Red → outer
    where
    outer = case second of
      Red → plain
      _ → plain
  _ → plain
