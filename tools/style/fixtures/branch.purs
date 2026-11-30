module Fixture.Branch where

priceFor tier base = case tier of
  Wholesale → base * (one - discount) + fee -- expect: branch-shape
  Retail → base

simpleArms tier base = case tier of
  Wholesale → wholesalePrice base
  Retail → base + fee
  Gift → { price: base, wrapped: true }
  Sample → [ base, fee ]
  Bulk → describe (wholesalePrice base)
  Staff → settings { price = base }
  Promo → -base
  Bundle → Pair base fee.amount

lambdaArm tier = case tier of
  Wholesale → \value → value -- expect: branch-shape
  Retail → identity

nestedIf tier flag = case tier of
  Wholesale → if flag then one else zero -- expect: branch-shape
  Retail → zero

operatorOnCall tier base = case tier of
  Wholesale → wholesalePrice base + fee -- expect: branch-shape
  Retail → base

twoCalls tier base = case tier of
  Wholesale → combine (price base) (fee base) -- expect: branch-shape
  Retail → base

guarded amount
  | amount > limit = clamp (low amount) (high amount) -- expect: branch-shape
  | otherwise = amount

doInBranch flag = if flag then do -- expect: branch-shape
  log message
  else pure unit
