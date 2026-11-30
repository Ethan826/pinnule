module Fixture.Eliminator where

labelFor found = case found of -- expect: eliminator
  Just name → describe name
  Nothing → unknown

orZero found = case found of -- expect: eliminator
  Just count → count
  _ → zero

report outcome = case outcome of -- expect: eliminator
  Left reason → explain reason
  Right value → summarize value

reversed found = case found of -- expect: eliminator
  Nothing → Left missing
  Just name → describe name

computedFallback found key = case found of
  Just name → describe name
  Nothing → missingKey key

workInArm found = case found of
  Just name → describe (trim name)
  Nothing → unknown

nestedPattern found = case found of
  Just (Tuple key value) → pair key value
  Nothing → unknown

mentionsBound found = case found of
  Just name → combine name name
  Nothing → unknown

threeArms shade = case shade of
  Just name → describe name
  Nothing → unknown
  _ → unknown
